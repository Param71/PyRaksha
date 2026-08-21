import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class GuardianSyncService {
  static final GuardianSyncService _instance = GuardianSyncService._internal();
  factory GuardianSyncService() => _instance;
  GuardianSyncService._internal();

  Timer? _syncTimer;
  StreamSubscription? _pingSubscription;
  final SupabaseClient _supabase = Supabase.instance.client;
  final Battery _battery = Battery();

  /// Reads the real device battery level.
  /// Returns null on platforms where battery_plus is unsupported (e.g. web).
  Future<int?> _getRealBatteryLevel() async {
    try {
      if (kIsWeb) return null; // battery_plus not supported on web
      return await _battery.batteryLevel;
    } catch (e) {
      debugPrint('GuardianSyncService: Battery read failed: $e');
      return null;
    }
  }

  /// Reads the real device GPS position.
  /// Returns null if location services are disabled or permission denied.
  Future<Position?> _getRealPosition() async {
    try {
      if (kIsWeb) return null;
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }

      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );
    } catch (e) {
      debugPrint('GuardianSyncService: Location read failed: $e');
      return null;
    }
  }

  Future<void> startSyncing() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    // 1. Sync Battery + Location every 60 seconds using real hardware
    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(const Duration(minutes: 1), (timer) async {
      try {
        final Map<String, dynamic> updates = {};

        // Read real battery level from device hardware
        final batteryLevel = await _getRealBatteryLevel();
        if (batteryLevel != null) {
          updates['battery_level'] = batteryLevel;
        }

        // Read real GPS position from device hardware
        final position = await _getRealPosition();
        if (position != null) {
          updates['last_latitude'] = position.latitude;
          updates['last_longitude'] = position.longitude;
          updates['last_location_update'] = DateTime.now().toUtc().toIso8601String();
        }

        if (updates.isNotEmpty) {
          await _supabase.from('profiles').update(updates).eq('id', user.id);
          debugPrint('GuardianSyncService: Synced ${updates.keys.join(', ')} — battery: ${batteryLevel ?? "n/a"}%');
        }
      } catch (e) {
        debugPrint('GuardianSyncService Error updating profile: $e');
      }
    });

    // 2. Listen for Guardian Check-In Pings
    _pingSubscription?.cancel();
    _pingSubscription = _supabase
        .from('guardian_pings')
        .stream(primaryKey: ['id'])
        .eq('target_user_id', user.id)
        .eq('status', 'pending')
        .listen((List<Map<String, dynamic>> pings) {
      if (pings.isNotEmpty) {
        // We received a ping!
        final latestPing = pings.last;
        debugPrint('GuardianSyncService: Received ping from Guardian ${latestPing['guardian_id']}');
        
        // Acknowledge it so it doesn't keep triggering
        _supabase.from('guardian_pings').update({
          'status': 'acknowledged',
          'acknowledged_at': DateTime.now().toIso8601String(),
        }).eq('id', latestPing['id']).then((_) {
          // TODO: In a real app, trigger a local notification or emergency loud sound
          // using flutter_local_notifications so the user knows they were pinged!
        });
      }
    });
  }

  void stopSyncing() {
    _syncTimer?.cancel();
    _pingSubscription?.cancel();
  }
}
