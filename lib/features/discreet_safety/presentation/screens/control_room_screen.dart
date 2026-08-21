import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/models/calibration_settings.dart';
import '../../../../core/services/calibration_settings_service.dart';
import '../../../../core/services/ringtone_audio_service.dart';
import '../../../../core/widgets/animated_pink_gradient_background.dart';
import '../../../discreet_safety/presentation/screens/fake_call_screen.dart';

class ControlRoomScreen extends StatefulWidget {
  const ControlRoomScreen({super.key});

  @override
  State<ControlRoomScreen> createState() => _ControlRoomScreenState();
}

class _ControlRoomScreenState extends State<ControlRoomScreen> {
  late TextEditingController _callerNameCtrl;
  late TextEditingController _callerNumCtrl;
  late double _homeRadius;
  late double _shakeSensitivity;
  late String _theme;
  late String _ringtone;
  late bool _autoSOSOnShake;

  double _currentShakeIntensity = 0.0;
  StreamSubscription? _accelerometerSub;

  @override
  void initState() {
    super.initState();
    final s = CalibrationSettingsService().settings;
    _callerNameCtrl = TextEditingController(text: s.fakeCallerName);
    _callerNumCtrl = TextEditingController(text: s.fakeCallerNumber);
    _homeRadius = s.homeRadiusMeters;
    _shakeSensitivity = s.shakeSensitivity;
    _theme = s.fakeCallTheme;
    _ringtone = s.fakeCallRingtone;
    _autoSOSOnShake = s.autoTriggerSOSOnShake;

    _startSensorMeter();
  }

  void _startSensorMeter() {
    try {
      _accelerometerSub = accelerometerEventStream().listen((event) {
        final double magnitude = (event.x.abs() + event.y.abs() + event.z.abs() - 9.8).clamp(0.0, 30.0);
        if (mounted) {
          setState(() {
            _currentShakeIntensity = magnitude;
          });
        }
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    RingtoneAudioService.stop();
    _callerNameCtrl.dispose();
    _callerNumCtrl.dispose();
    _accelerometerSub?.cancel();
    super.dispose();
  }

  Future<void> _saveSettings() async {
    RingtoneAudioService.stop();
    final updated = CalibrationSettings(
      fakeCallerName: _callerNameCtrl.text.trim().isNotEmpty ? _callerNameCtrl.text.trim() : 'Emergency Contact',
      fakeCallerNumber: _callerNumCtrl.text.trim(),
      fakeCallTheme: _theme,
      fakeCallRingtone: _ringtone,
      homeRadiusMeters: _homeRadius,
      shakeSensitivity: _shakeSensitivity,
      autoTriggerSOSOnShake: _autoSOSOnShake,
    );

    await CalibrationSettingsService().updateSettings(updated);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✓ Control Room Settings Calibrated & Saved!', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700)),
          backgroundColor: AppTheme.primaryPink(context),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.white.withValues(alpha: 0.92),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppTheme.textDark(context), size: 20),
          onPressed: () {
            RingtoneAudioService.stop();
            Navigator.pop(context);
          },
        ),
        title: Text(
          'The Control Room • Calibration',
          style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 18, color: AppTheme.textDark(context)),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.check_rounded, color: AppTheme.primaryPink(context), size: 18),
            onPressed: _saveSettings,
          ),
        ],
      ),
      body: AnimatedPinkGradientBackground(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. FAKE CALL CONFIGURATION
            _buildSectionHeader('📞 Fake Call Discrete Configurator', 'Customize the caller identity, ringtone sound & interface theme for rapid social exit.'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [AppTheme.shadowSoft(context)],
                border: Border.all(color: const Color(0xFFFCE4EC)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _callerNameCtrl,
                    decoration: InputDecoration(
                      labelText: 'Discreet Caller Name',
                      hintText: 'e.g. Dad (Home), Police Control, Boss',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _callerNumCtrl,
                    decoration: InputDecoration(
                      labelText: 'Caller Number',
                      hintText: 'e.g. +91 98765 43210',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // UI Theme
                  Text('OS Interface Theme:', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 13)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _buildThemeChip('iOS', '🍎 iOS Call Screen'),
                      const SizedBox(width: 10),
                      _buildThemeChip('Android', '🤖 Android Material'),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Ringtone Melody Selection & Preview
                  Text('🎵 Ringtone Melody & Sound:', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 13)),
                  const SizedBox(height: 8),
                  ValueListenableBuilder<String?>(
                    valueListenable: RingtoneAudioService.playingRingtoneNotifier,
                    builder: (context, playingTone, _) {
                      return Column(
                        children: RingtoneAudioService.availableRingtones.map((tone) {
                          final isSel = _ringtone == tone;
                          final isPlaying = playingTone == tone;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: isSel ? AppTheme.primaryPink(context).withValues(alpha: 0.08) : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSel ? AppTheme.primaryPink(context) : const Color(0xFFEEEEEE),
                                width: 1.2,
                              ),
                            ),
                            child: Row(
                              children: [
                                Radio<String>(
                                  value: tone,
                                  groupValue: _ringtone,
                                  activeColor: AppTheme.primaryPink(context),
                                  onChanged: (val) {
                                    if (val != null) setState(() => _ringtone = val);
                                  },
                                ),
                                Expanded(
                                  child: Text(
                                    tone,
                                    style: GoogleFonts.urbanist(
                                      fontWeight: isSel ? FontWeight.w800 : FontWeight.w600,
                                      fontSize: 13,
                                      color: isSel ? AppTheme.primaryPink(context) : AppTheme.textDark(context),
                                    ),
                                  ),
                                ),
                                if (tone != 'Silent / Vibrate Only')
                                  IconButton(
                                    icon: Icon(
                                      isPlaying ? Icons.stop_circle_rounded : Icons.play_circle_fill_rounded,
                                      color: isPlaying ? const Color(0xFFD32F2F) : AppTheme.primaryPink(context),
                                      size: 26,
                                    ),
                                    tooltip: isPlaying ? 'Stop' : 'Listen',
                                    onPressed: () {
                                      if (isPlaying) {
                                        RingtoneAudioService.stop();
                                      } else {
                                        RingtoneAudioService.previewRingtone(tone);
                                      }
                                    },
                                  ),
                              ],
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                  const SizedBox(height: 14),

                  // Test Call Button
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        RingtoneAudioService.stop();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (ctx) => FakeCallScreen(callerName: _callerNameCtrl.text.trim()),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: AppTheme.primaryPink(context), width: 1.4),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      icon: const Icon(Icons.phone_in_talk_rounded, size: 18),
                      label: Text('Launch Simulated Call Preview', style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 13)),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // 2. VICINITY GEOFENCING
            _buildSectionHeader('📍 Vicinity Geofencing (Home Safe Zone)', 'Intelligently toggles whereabouts sharing when exiting your safe perimeter.'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [AppTheme.shadowSoft(context)],
                border: Border.all(color: const Color(0xFFFCE4EC)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Safe Home Radius:', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 14)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryPink(context).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${_homeRadius.round()} Meters (${(_homeRadius / 1000).toStringAsFixed(1)} km)',
                          style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 12, color: AppTheme.primaryPink(context)),
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: _homeRadius,
                    min: 200,
                    max: 3000,
                    divisions: 14,
                    activeColor: AppTheme.primaryPink(context),
                    onChanged: (v) => setState(() => _homeRadius = v),
                  ),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFBFBFB),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFF0F0F0)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.home_work_outlined, color: AppTheme.primaryPink(context), size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Calibrated for your home address. When outside this boundary, "Sharing Whereabouts" turns ON automatically.',
                            style: GoogleFonts.urbanist(fontSize: 12, color: AppTheme.textMuted(context), height: 1.3),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // 3. HARDWARE SHAKE CALIBRATION
            _buildSectionHeader('📳 Hardware Shake Calibration', 'Adjust accelerometer sensitivity to prevent false alarms during active transit.'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [AppTheme.shadowSoft(context)],
                border: Border.all(color: const Color(0xFFFCE4EC)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Shake Trigger Sensitivity:', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 14)),
                      Text(
                        _shakeSensitivity < 2.0
                            ? 'Low (Firm Shake)'
                            : _shakeSensitivity < 3.5
                                ? 'Medium (Balanced)'
                                : 'High (Light Shake)',
                        style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 12, color: AppTheme.primaryPink(context)),
                      ),
                    ],
                  ),
                  Slider(
                    value: _shakeSensitivity,
                    min: 1.0,
                    max: 5.0,
                    divisions: 8,
                    activeColor: AppTheme.primaryPink(context),
                    onChanged: (v) => setState(() => _shakeSensitivity = v),
                  ),
                  const SizedBox(height: 8),

                  // Real-time sensor test meter
                  Text('Live Accelerometer Shake Meter:', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 12, color: AppTheme.textDark(context))),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: (_currentShakeIntensity / 25.0).clamp(0.0, 1.0),
                      minHeight: 12,
                      backgroundColor: const Color(0xFFF0E5EB),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        _currentShakeIntensity > (_shakeSensitivity * 4.0) ? const Color(0xFFD32F2F) : AppTheme.primaryPink(context),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Shake your phone right now to test threshold (Current: ${_currentShakeIntensity.toStringAsFixed(1)})',
                    style: GoogleFonts.urbanist(fontSize: 11, color: AppTheme.textMuted(context)),
                  ),
                  const SizedBox(height: 12),

                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Auto-Trigger SOS on Violent Shake', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 13.5)),
                    subtitle: Text('Instantly initiates countdown when violent shaking is sustained', style: GoogleFonts.urbanist(fontSize: 11.5, color: AppTheme.textMuted(context))),
                    value: _autoSOSOnShake,
                    activeColor: AppTheme.primaryPink(context),
                    onChanged: (v) => setState(() => _autoSOSOnShake = v),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Save Action
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _saveSettings,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryPink(context),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
                child: Text('Save All Calibrations', style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 15)),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    ),
  );
  }

  Widget _buildThemeChip(String value, String label) {
    final isSel = _theme == value;
    return ChoiceChip(
      label: Text(label, style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, color: isSel ? Colors.white : AppTheme.textDark(context))),
      selected: isSel,
      selectedColor: AppTheme.primaryPink(context),
      onSelected: (_) => setState(() => _theme = value),
    );
  }

  Widget _buildSectionHeader(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 16, color: AppTheme.textDark(context))),
        const SizedBox(height: 2),
        Text(subtitle, style: GoogleFonts.urbanist(fontSize: 12, color: AppTheme.textMuted(context))),
      ],
    );
  }
}
