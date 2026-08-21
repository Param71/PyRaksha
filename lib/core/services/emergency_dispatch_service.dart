import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import 'package:background_sms/background_sms.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io' show Platform;
import '../models/loved_one_contact.dart';
import 'audio_evidence_service.dart';
import 'background_tracking_service.dart';
import 'auth_service.dart';
import 'loved_ones_service.dart';
import 'notification_service.dart';
import 'profile_sync_service.dart';
import 'supabase_service.dart';

class EmergencyDispatchService {
  static String _getUserStorageKey() {
    final userId = AuthService().profile?.id ?? 'guest';
    return 'pyraksha_loved_ones_$userId';
  }

  /// Retrieves user-scoped emergency contacts from SharedPreferences
  static Future<List<LovedOneContact>> getStoredContacts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? jsonStr = prefs.getString(_getUserStorageKey());
      
      List<LovedOneContact> localContacts = [];
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(jsonStr);
        localContacts = decoded.map((item) => LovedOneContact.fromJson(item)).toList();
      }

      // Try pulling from cloud
      final userId = AuthService().profile?.id ?? 'guest';
      if (userId != 'guest') {
        final cloudContacts = await ProfileSyncService.pullEmergencyContacts(userId);
        if (cloudContacts.isNotEmpty) {
          // If we have cloud contacts, sync them down
          saveContacts(cloudContacts, syncToCloud: false);
          return cloudContacts;
        }
      }

      return localContacts;
    } catch (e) {
      debugPrint('Error loading emergency contacts: $e');
    }
    return [];
  }

  /// Saves user-scoped emergency contacts to SharedPreferences and Cloud
  static Future<void> saveContacts(List<LovedOneContact> contacts, {bool syncToCloud = true}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String jsonStr = jsonEncode(contacts.map((c) => c.toJson()).toList());
      await prefs.setString(_getUserStorageKey(), jsonStr);
      
      if (syncToCloud) {
        final userId = AuthService().profile?.id ?? 'guest';
        if (userId != 'guest') {
          await ProfileSyncService.pushEmergencyContacts(userId, contacts);
        }
      }
    } catch (e) {
      debugPrint('Error saving emergency contacts: $e');
    }
  }

  /// Fetches current GPS Coordinates with maximum precision.
  /// Uses LocationAccuracy.best to bypass cached/fused positions
  /// and get a fresh GPS fix. Falls back to last known if timeout.
  static Future<Position?> getCurrentPosition() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        debugPrint('Location services are disabled.');
        return null;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return null;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return null;
      }

      try {
        // Primary: Request a fresh GPS fix with maximum accuracy bypassing cached location
        return await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.best,
          timeLimit: const Duration(seconds: 15),
          forceAndroidLocationManager: !kIsWeb,
        );
      } catch (e) {
        debugPrint('Fresh GPS fix timed out, trying last known: $e');
        
        // Fallback: Use last known position if it's recent (< 60 seconds), NOT supported on Web
        if (!kIsWeb) {
          try {
            final lastKnown = await Geolocator.getLastKnownPosition();
            if (lastKnown != null) {
              final age = DateTime.now().difference(lastKnown.timestamp);
              if (age.inSeconds < 60) {
                debugPrint('Using recent last-known position (${age.inSeconds}s old)');
                return lastKnown;
              }
            }
          } catch (fallbackError) {
            debugPrint('Last known position error: $fallbackError');
          }
        }
        
        // Final retry with slightly relaxed accuracy
        final pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 10),
          forceAndroidLocationManager: !kIsWeb,
        );
        return pos;
      }
    } catch (e) {
      debugPrint('Final GPS fix failed: $e');
      
      // Web Fallback: Desktop browsers without GPS hardware often hang or timeout.
      // Use IP-based location as a final safety net for the Web platform.
      if (kIsWeb) {
        debugPrint('Attempting IP-based geolocation fallback for Web...');
        try {
          final response = await http.get(Uri.parse('http://ip-api.com/json/')).timeout(const Duration(seconds: 5));
          if (response.statusCode == 200) {
            final data = jsonDecode(response.body);
            if (data['lat'] != null && data['lon'] != null) {
              debugPrint('IP-based location success: ${data['city']}');
              return Position(
                latitude: (data['lat'] as num).toDouble(),
                longitude: (data['lon'] as num).toDouble(),
                timestamp: DateTime.now(),
                accuracy: 5000.0, // 5km approximate accuracy
                altitude: 0.0,
                altitudeAccuracy: 0.0,
                heading: 0.0,
                headingAccuracy: 0.0,
                speed: 0.0,
                speedAccuracy: 0.0,
              );
            }
          }
        } catch (ipError) {
          debugPrint('IP-based geolocation also failed: $ipError');
        }
        
        // Final Hardcoded Web Fallback (Simulated GPS for Web Emulator)
        debugPrint('Using simulated Web GPS fallback');
        return Position(
          latitude: 20.5937, // Center of India as neutral fallback
          longitude: 78.9629,
          timestamp: DateTime.now(),
          accuracy: 500.0,
          altitude: 0.0,
          altitudeAccuracy: 0.0,
          heading: 0.0,
          headingAccuracy: 0.0,
          speed: 0.0,
          speedAccuracy: 0.0,
        );
      }
      
      return null;
    }
  }


  /// Master Emergency SOS Multi-Channel Dispatcher (SMS, WhatsApp, Email, Audio Vault, Backend API)
  static const String _customCallKey = 'pyraksha_emergency_quick_call_number';

  /// Gets the user-configured quick call number (default: 181 National Women Helpline)
  static Future<String> getCustomCallNumber() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_customCallKey) ?? '181';
    } catch (_) {
      return '181';
    }
  }

  /// Sets the user-configured quick call number
  static Future<void> setCustomCallNumber(String number) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_customCallKey, number.trim());
    } catch (e) {
      debugPrint('Error saving custom call number: $e');
    }
  }

  /// Master Emergency SOS Multi-Channel Dispatcher (SMS, WhatsApp, Email, Audio Vault, Backend API)
  static Future<Map<String, dynamic>> executeEmergencySOS({
    required String triggerMethod,
    String? customAddress,
  }) async {
    final contacts = await getStoredContacts();
    final lovedOnes = LovedOnesService().contacts;
    final userProfile = AuthService().profile;
    final position = await getCurrentPosition();
    final lat = position?.latitude;
    final lng = position?.longitude;
    final mapsUrl = (position != null)
        ? 'https://maps.google.com/?q=${position.latitude},${position.longitude}'
        : 'Location pending';
    final userName = userProfile?.name.isNotEmpty == true ? userProfile!.name : 'PyRaksha User';
    final bloodGroup = userProfile?.bloodGroup.isNotEmpty == true ? userProfile!.bloodGroup : 'Not Specified';
    final org = userProfile?.organization.isNotEmpty == true ? ' (${userProfile!.organization})' : '';

    final alertMessage = '🚨 EMERGENCY SOS! I am in immediate danger and need emergency assistance!\n\n'
        '👤 Sender: $userName$org\n'
        '🩸 Blood Group: $bloodGroup\n'
        '📍 Live GPS Location: $mapsUrl\n'
        '⚠️ Triggered via PyRaksha Women Safety Shield ($triggerMethod)';

    int smsCount = 0;
    int waCount = 0;
    int emailCount = 0;

    // 1. Create Server-Authenticated SOS Incident
    String incidentId = 'inc_${DateTime.now().millisecondsSinceEpoch}'; // Fallback
    final client = SupabaseService.client;
    
    if (client != null && userProfile?.id != null) {
      try {
        // Read real battery level from device hardware
        int? realBattery;
        try {
          if (!kIsWeb) realBattery = await Battery().batteryLevel;
        } catch (_) {}

        // Create the primary SOS record
        final response = await client.from('sos_incidents').insert({
          'user_id': userProfile!.id,
          'status': 'active',
          'trigger_method': triggerMethod,
          'battery_level': realBattery,
          'start_latitude': lat,
          'start_longitude': lng,
          'start_address': customAddress,
        }).select('id').single();
        
        if (response['id'] != null) {
          incidentId = response['id'];
          
          // Store active SOS ID for background location pinger
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('active_sos_id', incidentId);
          
          // Insert initial ping
          await client.from('sos_location_pings').insert({
            'sos_id': incidentId,
            'latitude': lat,
            'longitude': lng,
            'accuracy_meters': position?.accuracy ?? 0.0,
            'speed_mps': position?.speed ?? 0.0,
            'heading_deg': position?.heading ?? 0.0,
          });
          
          debugPrint('Successfully persisted SOS incident to Supabase: $incidentId');
        }
      } catch (e) {
        debugPrint('Failed to persist SOS to Supabase (using offline fallback): $e');
      }
    }

    // 2. Start Ambient Background Audio Recording (15s snippet -> Supabase Vault)
    AudioEvidenceService.recordSOSAmbientEvidence(incidentId: incidentId);

    // 2. Start Persistent Background Foreground Tracking
    BackgroundTrackingService.start();

    // 3. Post Urgent In-App Notification
    final totalContacts = contacts.length + lovedOnes.length;
    NotificationService().addNotification(
      title: '🚨 Emergency SOS Dispatched ($triggerMethod)',
      message: (lat != null && lng != null)
          ? 'Broadcasting live GPS (${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}) to $totalContacts trusted contacts.'
          : 'Broadcasting emergency alert to $totalContacts trusted contacts.',
      category: NotificationCategory.sos,
      deepLinkRoute: 'loved_ones',
    );

    // Collect all unique phone numbers from both sources
    final Set<String> phoneNumbers = {};
    for (final c in contacts) {
      if (c.phone.trim().isNotEmpty) phoneNumbers.add(c.phone.trim());
    }
    for (final lo in lovedOnes) {
      if (lo.phone.trim().isNotEmpty) phoneNumbers.add(lo.phone.trim());
    }

    // 4. Multi-Channel Dispatch: SMS Intent to all emergency contacts
    for (final rawPhone in phoneNumbers) {
      final cleanPhone = rawPhone.replaceAll(RegExp(r'[^0-9+]'), '');
      bool smsSent = false;
      
      // Try Silent SMS first (Android Only)
      if (!kIsWeb && Platform.isAndroid) {
        try {
          if (await Permission.sms.request().isGranted) {
            SmsStatus result = await BackgroundSms.sendMessage(
              phoneNumber: cleanPhone, 
              message: alertMessage,
            );
            if (result == SmsStatus.sent) {
              smsCount++;
              smsSent = true;
            }
          }
        } catch (e) {
          debugPrint('Silent SMS error for $cleanPhone: $e');
        }
      }

      // Fallback to external SMS App intent if Silent SMS failed or not supported
      if (!smsSent) {
        try {
          final smsUri = Uri.parse('sms:$cleanPhone?body=${Uri.encodeComponent(alertMessage)}');
          if (await canLaunchUrl(smsUri)) {
            await launchUrl(smsUri, mode: LaunchMode.externalApplication);
            smsCount++;
          }
        } catch (e) {
          debugPrint('SMS launch error for $cleanPhone: $e');
        }
      }
    }

    // Fallback broadcast SMS if no specific contact had SMS dispatched
    if (smsCount == 0 && phoneNumbers.isNotEmpty) {
      try {
        final primaryPhone = phoneNumbers.first.replaceAll(RegExp(r'[^0-9+]'), '');
        final smsUri = Uri.parse('sms:$primaryPhone?body=${Uri.encodeComponent(alertMessage)}');
        await launchUrl(smsUri, mode: LaunchMode.externalApplication);
        smsCount++;
      } catch (e) {
        debugPrint('Fallback SMS error: $e');
      }
    }

    // 5. Multi-Channel Dispatch: WhatsApp
    for (final rawPhone in phoneNumbers) {
      final cleanPhone = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
      if (cleanPhone.isNotEmpty) {
        try {
          final waUri = Uri.parse('https://wa.me/$cleanPhone?text=${Uri.encodeComponent(alertMessage)}');
          if (await canLaunchUrl(waUri)) {
            await launchUrl(waUri, mode: LaunchMode.externalApplication);
            waCount++;
          } else {
            // Try direct whatsapp scheme
            final waAppUri = Uri.parse('whatsapp://send?phone=$cleanPhone&text=${Uri.encodeComponent(alertMessage)}');
            if (await canLaunchUrl(waAppUri)) {
              await launchUrl(waAppUri, mode: LaunchMode.externalApplication);
              waCount++;
            }
          }
        } catch (e) {
          debugPrint('WhatsApp launch error for $cleanPhone: $e');
        }
      }
    }

    // Fallback WhatsApp broadcast
    if (waCount == 0) {
      try {
        final generalWaUri = Uri.parse('whatsapp://send?text=${Uri.encodeComponent(alertMessage)}');
        if (await canLaunchUrl(generalWaUri)) {
          await launchUrl(generalWaUri, mode: LaunchMode.externalApplication);
          waCount++;
        }
      } catch (_) {}
    }

    // 6. Multi-Channel Dispatch: Email
    final primaryEmail = userProfile?.email;
    if (primaryEmail != null && primaryEmail.isNotEmpty) {
      try {
        final emailUri = Uri.parse(
          'mailto:$primaryEmail?subject=${Uri.encodeComponent("[EMERGENCY SOS ALERT] Immediate Assistance Required - $userName")}&body=${Uri.encodeComponent(alertMessage)}',
        );
        if (await canLaunchUrl(emailUri)) {
          await launchUrl(emailUri, mode: LaunchMode.externalApplication);
          emailCount++;
        }
      } catch (e) {
        debugPrint('Email launch error: $e');
      }
    }

    // (Optional) Here you might trigger a Supabase Edge Function directly 
    // or rely on a DB webhook as configured in the backend, removing the localhost call.

    return {
      'status': 'DISPATCHED',
      'latitude': lat,
      'longitude': lng,
      'maps_url': mapsUrl,
      'alert_message': alertMessage,
      'sms_sent_count': smsCount,
      'whatsapp_sent_count': waCount,
      'email_sent_count': emailCount,
      'contacts_notified': phoneNumbers.length,
    };
  }

  /// Direct Emergency Phone Call Dialer (Custom configured number, 181, or 112)
  static Future<void> dialEmergency([String? number]) async {
    final targetNumber = (number != null && number.trim().isNotEmpty)
        ? number.trim()
        : await getCustomCallNumber();
    final cleanNumber = targetNumber.replaceAll(RegExp(r'[^0-9+]'), '');
    final telUri = Uri.parse('tel:$cleanNumber');
    try {
      await launchUrl(telUri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Error launching dialer for $cleanNumber: $e');
    }
  }
}
