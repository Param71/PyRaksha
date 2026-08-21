import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:audioplayers/audioplayers.dart';

class RingtoneAudioService {
  static final AudioPlayer _player = AudioPlayer();
  static bool _isPlaying = false;
  static String? _currentPlayingRingtone;
  static final ValueNotifier<String?> playingRingtoneNotifier = ValueNotifier<String?>(null);

  static const List<String> availableRingtones = [
    'Classic Marimba',
    'Opening Chime',
    'Reflection Harmonic',
    'Nexus Galaxy',
    'Vintage Bell',
    'Silent / Vibrate Only',
  ];

  static bool get isPlaying => _isPlaying;
  static String? get currentPlayingRingtone => _currentPlayingRingtone;

  /// Starts looping the selected ringtone
  static Future<void> playRingtone(String ringtoneName, {bool loop = true}) async {
    if (ringtoneName == 'Silent / Vibrate Only') {
      await stop();
      return;
    }

    try {
      await stop();

      final bytes = _generateRingtoneWav(ringtoneName);
      if (bytes.isEmpty) return;

      _isPlaying = true;
      _currentPlayingRingtone = ringtoneName;
      playingRingtoneNotifier.value = ringtoneName;

      await _player.setReleaseMode(loop ? ReleaseMode.loop : ReleaseMode.stop);
      await _player.setVolume(1.0);
      await _player.play(BytesSource(bytes));
      debugPrint('[RingtoneAudioService] Playing ringtone: $ringtoneName');
    } catch (e) {
      debugPrint('[RingtoneAudioService] Playback error: $e');
      _isPlaying = false;
      _currentPlayingRingtone = null;
      playingRingtoneNotifier.value = null;
    }
  }

  /// Preview a ringtone for 4 seconds then stop
  static Future<void> previewRingtone(String ringtoneName) async {
    if (_isPlaying && _currentPlayingRingtone == ringtoneName) {
      await stop();
      return;
    }

    await playRingtone(ringtoneName, loop: false);

    // Auto-stop preview after 5 seconds if not stopped manually
    Future.delayed(const Duration(seconds: 5), () {
      if (_isPlaying && _currentPlayingRingtone == ringtoneName) {
        stop();
      }
    });
  }

  /// Stops current ringtone playback
  static Future<void> stop() async {
    try {
      _isPlaying = false;
      _currentPlayingRingtone = null;
      playingRingtoneNotifier.value = null;
      await _player.stop();
    } catch (e) {
      debugPrint('[RingtoneAudioService] Stop error: $e');
    }
  }

  /// Generates a valid 16-bit PCM WAV audio byte array in-memory for the given melody
  static Uint8List _generateRingtoneWav(String ringtoneName) {
    const int sampleRate = 22050;

    List<_Note> notes = [];

    switch (ringtoneName) {
      case 'Opening Chime':
        notes = [
          _Note(659.25, 0.18, 0.9), // E5
          _Note(830.61, 0.18, 0.9), // G#5
          _Note(987.77, 0.18, 0.9), // B5
          _Note(1318.51, 0.45, 1.0), // E6
          _Note(0, 0.3, 0.0), // Rest
          _Note(987.77, 0.18, 0.8), // B5
          _Note(1318.51, 0.55, 1.0), // E6
          _Note(0, 0.8, 0.0), // Pause before loop
        ];
        break;

      case 'Reflection Harmonic':
        notes = [
          _Note(587.33, 0.22, 0.8), // D5
          _Note(739.99, 0.22, 0.8), // F#5
          _Note(880.00, 0.22, 0.9), // A5
          _Note(1174.66, 0.5, 1.0), // D6
          _Note(0, 0.2, 0.0),
          _Note(880.00, 0.2, 0.8),
          _Note(1174.66, 0.6, 0.9),
          _Note(0, 0.8, 0.0),
        ];
        break;

      case 'Nexus Galaxy':
        notes = [
          _Note(783.99, 0.12, 0.85), // G5
          _Note(1174.66, 0.12, 0.9), // D6
          _Note(987.77, 0.12, 0.85), // B5
          _Note(1567.98, 0.35, 1.0), // G6
          _Note(0, 0.15, 0.0),
          _Note(1174.66, 0.12, 0.8),
          _Note(1567.98, 0.45, 0.95),
          _Note(0, 0.7, 0.0),
        ];
        break;

      case 'Vintage Bell':
        // Old-school dual-frequency telephone ring pulse (853Hz + 960Hz)
        notes = [
          _Note(853.0, 0.4, 0.95, isDualTone: true, freq2: 960.0),
          _Note(0, 0.15, 0.0),
          _Note(853.0, 0.4, 0.95, isDualTone: true, freq2: 960.0),
          _Note(0, 1.0, 0.0), // Standard ring pause
        ];
        break;

      case 'Classic Marimba':
      default:
        // Authentic Marimba sequence: A5, E5, C#5, A4, E5, A5
        notes = [
          _Note(880.00, 0.16, 0.9), // A5
          _Note(659.25, 0.16, 0.85), // E5
          _Note(554.37, 0.16, 0.85), // C#5
          _Note(440.00, 0.22, 0.9), // A4
          _Note(0, 0.1, 0.0),
          _Note(659.25, 0.16, 0.85), // E5
          _Note(880.00, 0.45, 1.0), // A5
          _Note(0, 0.8, 0.0), // Loop pause
        ];
        break;
    }

    return _synthesizeWav(notes, sampleRate: sampleRate);
  }

  static Uint8List _synthesizeWav(List<_Note> notes, {required int sampleRate}) {
    // 1. Calculate total duration and sample count
    double totalDuration = 0;
    for (final n in notes) {
      totalDuration += n.durationSec;
    }
    final int numSamples = (totalDuration * sampleRate).toInt();
    final int byteLength = numSamples * 2; // 16-bit mono = 2 bytes per sample

    // 2. Build 44-byte WAV header
    final ByteData header = ByteData(44);
    // "RIFF"
    header.setUint8(0, 0x52);
    header.setUint8(1, 0x49);
    header.setUint8(2, 0x46);
    header.setUint8(3, 0x46);
    // Chunk size: 36 + SubChunk2Size
    header.setUint32(4, 36 + byteLength, Endian.little);
    // "WAVE"
    header.setUint8(8, 0x57);
    header.setUint8(9, 0x41);
    header.setUint8(10, 0x56);
    header.setUint8(11, 0x45);
    // "fmt "
    header.setUint8(12, 0x66);
    header.setUint8(13, 0x6D);
    header.setUint8(14, 0x74);
    header.setUint8(15, 0x20);
    // Subchunk1Size: 16 for PCM
    header.setUint32(16, 16, Endian.little);
    // AudioFormat: 1 (PCM)
    header.setUint16(20, 1, Endian.little);
    // NumChannels: 1 (Mono)
    header.setUint16(22, 1, Endian.little);
    // SampleRate
    header.setUint32(24, sampleRate, Endian.little);
    // ByteRate: SampleRate * NumChannels * BitsPerSample/8
    header.setUint32(28, sampleRate * 2, Endian.little);
    // BlockAlign: NumChannels * BitsPerSample/8
    header.setUint16(32, 2, Endian.little);
    // BitsPerSample: 16
    header.setUint16(34, 16, Endian.little);
    // "data"
    header.setUint8(36, 0x64);
    header.setUint8(37, 0x61);
    header.setUint8(38, 0x74);
    header.setUint8(39, 0x61);
    // Subchunk2Size: byteLength
    header.setUint32(40, byteLength, Endian.little);

    // 3. Render PCM audio samples
    final Uint8List result = Uint8List(44 + byteLength);
    result.setRange(0, 44, header.buffer.asUint8List());

    final ByteData pcmData = ByteData.view(result.buffer, 44, byteLength);
    int sampleIndex = 0;

    for (final note in notes) {
      final int noteSamples = (note.durationSec * sampleRate).toInt();
      for (int i = 0; i < noteSamples; i++) {
        if (sampleIndex >= numSamples) break;

        double sampleVal = 0.0;
        if (note.freqHz > 0) {
          final double t = i / sampleRate;
          // Smooth ADSR envelope: Fast attack (10ms) and exponential decay
          const double attackTime = 0.015;
          double env = 1.0;
          if (t < attackTime) {
            env = t / attackTime;
          } else {
            env = exp(-3.0 * (t - attackTime) / note.durationSec);
          }

          if (note.isDualTone && note.freq2 != null) {
            final double s1 = sin(2 * pi * note.freqHz * t);
            final double s2 = sin(2 * pi * note.freq2! * t);
            sampleVal = 0.5 * (s1 + s2) * note.amplitude * env;
          } else {
            // Add subtle second harmonic for warmth
            final double f1 = sin(2 * pi * note.freqHz * t);
            final double f2 = 0.25 * sin(2 * pi * note.freqHz * 2 * t);
            sampleVal = (f1 + f2) * 0.8 * note.amplitude * env;
          }
        }

        // Clamp to 16-bit signed integer range (-32768 to 32767)
        final int intSample = (sampleVal * 32767.0).clamp(-32768.0, 32767.0).toInt();
        pcmData.setInt16(sampleIndex * 2, intSample, Endian.little);
        sampleIndex++;
      }
    }

    return result;
  }
}

class _Note {
  final double freqHz;
  final double durationSec;
  final double amplitude;
  final bool isDualTone;
  final double? freq2;

  _Note(
    this.freqHz,
    this.durationSec,
    this.amplitude, {
    this.isDualTone = false,
    this.freq2,
  });
}
