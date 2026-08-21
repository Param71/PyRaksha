import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/app_config.dart';

class SupabaseService {
  static bool _isInitialized = false;

  /// Initializes Supabase Flutter SDK
  static Future<void> initialize() async {
    if (_isInitialized) return;
    try {
      if (!AppConfig.hasSupabase) {
        debugPrint('Supabase credentials not configured yet. Running in offline-first mode.');
        return;
      }
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        anonKey: AppConfig.supabaseAnonKey,
      );
      _isInitialized = true;
      debugPrint('Supabase connected successfully.');
    } catch (e) {
      debugPrint('Supabase initialization failed: $e');
    }
  }

  static SupabaseClient? get client {
    if (!_isInitialized) return null;
    return Supabase.instance.client;
  }

  /// Uploads evidence to a private, owner-scoped storage path.
  static Future<String?> uploadEvidenceClip({
    required File audioFile,
    required String incidentId,
  }) async {
    final sb = client;
    if (sb == null) {
      debugPrint('Supabase not connected. Saved audio locally at: ${audioFile.path}');
      return null;
    }

    try {
      final user = sb.auth.currentUser;
      if (user == null) return null;
      final fileName = 'sos_${incidentId}_${DateTime.now().millisecondsSinceEpoch}.m4a';
      final path = '${user.id}/recordings/$fileName';

      await sb.storage.from('evidence_vault').upload(
        path,
        audioFile,
        fileOptions: const FileOptions(cacheControl: '3600', upsert: false),
      );

      // Private buckets must be accessed through a short-lived signed URL by
      // an authorised user; never publish evidence URLs.
      debugPrint('Evidence clip uploaded to private Supabase storage: $path');
      return path;
    } catch (e) {
      debugPrint('Error uploading evidence to Supabase: $e');
      return null;
    }
  }
}
