import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:audioplayers/audioplayers.dart';
import 'supabase_service.dart';

class AudioEvidenceService {
  static final AudioRecorder _recorder = AudioRecorder();
  static final AudioPlayer _sirenPlayer = AudioPlayer();
  static bool _isRecording = false;
  static bool _isSirenPlaying = false;

  /// Records a 15-second ambient audio clip secretly in the background and uploads it to Supabase Storage
  static Future<String?> recordSOSAmbientEvidence({required String incidentId}) async {
    if (_isRecording) return null;

    try {
      final hasPermission = await _recorder.hasPermission();
      if (!hasPermission) {
        debugPrint('Microphone permission not granted.');
        return null;
      }

      final dir = await getTemporaryDirectory();
      final filePath = '${dir.path}/evidence_${incidentId}_${DateTime.now().millisecondsSinceEpoch}.m4a';

      _isRecording = true;
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 64000, sampleRate: 44100),
        path: filePath,
      );

      debugPrint('Background ambient audio recording started: $filePath');

      // Record for 15 seconds then automatically stop & upload
      Future.delayed(const Duration(seconds: 15), () async {
        if (_isRecording) {
          final path = await _recorder.stop();
          _isRecording = false;
          debugPrint('Recording finished. File saved at: $path');

          if (path != null) {
            final file = File(path);
            if (await file.exists()) {
              final uploadedPath = await SupabaseService.uploadEvidenceClip(
                audioFile: file,
                incidentId: incidentId,
              );
              
              if (uploadedPath != null && !incidentId.startsWith('inc_')) {
                try {
                  final client = SupabaseService.client;
                  if (client != null) {
                    await client.from('evidence_records').insert({
                      'sos_id': incidentId,
                      'storage_path': uploadedPath,
                      'media_type': 'audio/m4a',
                    });
                    debugPrint('Evidence record created in database for $incidentId.');
                  }
                } catch (e) {
                  debugPrint('Failed to insert evidence record: $e');
                }
              }
            }
          }
        }
      });

      return filePath;
    } catch (e) {
      debugPrint('Audio recording error: $e');
      _isRecording = false;
      return null;
    }
  }

  /// Toggles loud distress siren sound
  static Future<void> toggleSirenAlarm() async {
    try {
      if (_isSirenPlaying) {
        await _sirenPlayer.stop();
        _isSirenPlaying = false;
      } else {
        _isSirenPlaying = true;
        await _sirenPlayer.setReleaseMode(ReleaseMode.loop);
        await _sirenPlayer.setVolume(1.0);
        // Play alert siren audio tone
        await _sirenPlayer.play(UrlSource('https://actions.google.com/sounds/v1/emergency/emergency_siren_short_burst.ogg'));
      }
    } catch (e) {
      debugPrint('Siren playback error: $e');
      _isSirenPlaying = false;
    }
  }

  static bool get isSirenPlaying => _isSirenPlaying;
}
