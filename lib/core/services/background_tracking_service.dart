import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'supabase_service.dart';

class BackgroundTrackingService {
  static const String notificationChannelId = 'pyraksha_safety_channel';
  static const int notificationId = 888;

  /// Initializes Foreground Background Service for Android & iOS
  static Future<void> initializeService() async {
    final service = FlutterBackgroundService();

    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      notificationChannelId,
      'PyRaksha Active Safety Protection',
      description: 'Keeps GPS tracking and shake detection active when the screen is locked.',
      importance: Importance.low,
    );

    final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
        FlutterLocalNotificationsPlugin();

    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: false,
        isForegroundMode: true,
        notificationChannelId: notificationChannelId,
        initialNotificationTitle: 'PyRaksha Active Protection',
        initialNotificationContent: 'GPS Live Guardian Monitoring is active',
        foregroundServiceNotificationId: notificationId,
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: onStart,
        onBackground: onIosBackground,
      ),
    );

    // Listen to background isolate events on the main thread
    service.on('update_location').listen((event) async {
      if (event == null) return;
      try {
        final client = SupabaseService.client;
        if (client == null) return;
        final user = client.auth.currentUser;
        if (user == null) return;

        // Check if location sharing is enabled
        final profile = await client.from('profiles').select('is_location_sharing_enabled, account_role').eq('id', user.id).maybeSingle();
        if (profile != null && profile['is_location_sharing_enabled'] == true && profile['account_role'] != 'guardian') {
          final Map<String, dynamic> profileUpdate = {
            'last_latitude': event['latitude'],
            'last_longitude': event['longitude'],
            'last_location_update': event['timestamp'],
          };
          // Include battery level if provided by background isolate
          if (event['battery_level'] != null) {
            profileUpdate['battery_level'] = event['battery_level'];
          }
          await client.from('profiles').update(profileUpdate).eq('id', user.id);
        }

        // Also check if there's an active SOS and push a ping
        final prefs = await SharedPreferences.getInstance();
        final activeSosId = prefs.getString('active_sos_id');
        if (activeSosId != null && activeSosId.isNotEmpty && !activeSosId.startsWith('inc_')) {
          await client.from('sos_location_pings').insert({
            'sos_id': activeSosId,
            'latitude': event['latitude'],
            'longitude': event['longitude'],
            'pinged_at': event['timestamp'],
            // Accuracy, speed, etc. can be added if the event includes them
          });
        }
      } catch (e) {
        debugPrint('Failed to sync location to Supabase: $e');
      }
    });
  }

  @pragma('vm:entry-point')
  static Future<bool> onIosBackground(ServiceInstance service) async {
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();
    return true;
  }

  @pragma('vm:entry-point')
  static void onStart(ServiceInstance service) async {
    DartPluginRegistrant.ensureInitialized();

    if (service is AndroidServiceInstance) {
      service.on('setAsForeground').listen((event) {
        service.setAsForegroundService();
      });

      service.on('setAsBackground').listen((event) {
        service.setAsBackgroundService();
      });
    }

    service.on('stopService').listen((event) {
      service.stopSelf();
    });

    // Periodic GPS Breadcrumb Tracker (Every 15 seconds)
    Timer.periodic(const Duration(seconds: 15), (timer) async {
      try {
        final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.best,
          timeLimit: const Duration(seconds: 5),
          forceAndroidLocationManager: true,
        );

        if (service is AndroidServiceInstance) {
          if (await service.isForegroundService()) {
            service.setForegroundNotificationInfo(
              title: 'PyRaksha Protection Active',
              content: 'Location: ${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}',
            );
          }
        }

        // Read real battery level from device hardware
        int? batteryLevel;
        try {
          batteryLevel = await Battery().batteryLevel;
        } catch (_) {}

        // Broadcast to app UI or Supabase
        service.invoke(
          'update_location',
          {
            'latitude': position.latitude,
            'longitude': position.longitude,
            'timestamp': DateTime.now().toIso8601String(),
            if (batteryLevel != null) 'battery_level': batteryLevel,
          },
        );
      } catch (e) {
        debugPrint('Background location fetch error: $e');
      }
    });
  }

  /// Starts the persistent background foreground service
  static Future<void> start() async {
    final service = FlutterBackgroundService();
    if (!await service.isRunning()) {
      await service.startService();
    }
  }

  /// Stops the background service
  static Future<void> stop() async {
    final service = FlutterBackgroundService();
    if (await service.isRunning()) {
      service.invoke('stopService');
    }
  }
}
