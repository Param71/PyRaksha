import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/calibration_settings_service.dart';
import '../../../../core/services/ringtone_audio_service.dart';
import '../../../../core/services/theme_service.dart';
import '../../../../core/widgets/animated_pink_gradient_background.dart';

class FakeCallScreen extends StatefulWidget {
  final String? callerName;
  const FakeCallScreen({super.key, this.callerName});

  @override
  State<FakeCallScreen> createState() => _FakeCallScreenState();
}

class _FakeCallScreenState extends State<FakeCallScreen> {
  AppThemePalette get palette => ThemeService().palette;

  late String _selectedCaller;
  late String _selectedRingtone;
  int _delaySeconds = 0;
  bool _isCallActive = false;
  bool _isCallAnswered = false;
  int _callDurationSeconds = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _selectedCaller = widget.callerName ?? 'Mother';
    _selectedRingtone = CalibrationSettingsService().settings.fakeCallRingtone;
  }

  final List<Map<String, String>> _callers = [
    {'name': 'Mother', 'phone': '+91 98765 43210', 'role': 'Parent'},
    {'name': 'Inspector Sharma', 'phone': '080-22942583', 'role': 'Police Officer'},
    {'name': 'Husband / Partner', 'phone': '+91 91234 56789', 'role': 'Family'},
    {'name': 'Cab Safety Verification', 'phone': '1800-SAFE-CAB', 'role': 'Emergency Dispatch'},
  ];

  void _triggerCall() {
    HapticFeedback.heavyImpact();
    if (_delaySeconds > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: palette.primaryAccent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          behavior: SnackBarBehavior.floating,
          content: Text(
            'Fake call scheduled in $_delaySeconds seconds...',
            style: GoogleFonts.urbanist(fontWeight: FontWeight.w700, color: Colors.white),
          ),
          duration: Duration(seconds: _delaySeconds),
        ),
      );
      Future.delayed(Duration(seconds: _delaySeconds), () {
        if (mounted) {
          setState(() => _isCallActive = true);
          RingtoneAudioService.playRingtone(_selectedRingtone);
        }
      });
    } else {
      setState(() => _isCallActive = true);
      RingtoneAudioService.playRingtone(_selectedRingtone);
    }
  }

  void _answerCall() {
    HapticFeedback.mediumImpact();
    RingtoneAudioService.stop();
    setState(() {
      _isCallAnswered = true;
      _callDurationSeconds = 0;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _callDurationSeconds++);
      }
    });
  }

  void _endCall() {
    HapticFeedback.mediumImpact();
    _timer?.cancel();
    RingtoneAudioService.stop();
    setState(() {
      _isCallActive = false;
      _isCallAnswered = false;
      _callDurationSeconds = 0;
    });
  }

  String _formatDuration(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  void dispose() {
    _timer?.cancel();
    RingtoneAudioService.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isCallActive) {
      return _buildIncomingCallView();
    }

    return ValueListenableBuilder<AppThemeMode>(
      valueListenable: ThemeService().themeModeNotifier,
      builder: (context, mode, _) {
        return Scaffold(
          backgroundColor: palette.bgPrimary,
          appBar: AppBar(
            backgroundColor: palette.surfaceCard.withValues(alpha: 0.94),
            elevation: 0,
            title: Text(
              'Realistic Fake Call',
              style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, color: palette.textTitle),
            ),
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: palette.textTitle),
              onPressed: () {
                HapticFeedback.lightImpact();
                RingtoneAudioService.stop();
                Navigator.pop(context);
              },
            ),
          ),
          body: AnimatedPinkGradientBackground(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Caller Selection
                  Text(
                    'Select Caller Profile',
                    style: GoogleFonts.urbanist(fontSize: 15, fontWeight: FontWeight.w800, color: palette.textTitle),
                  ),
                  const SizedBox(height: 12),
                  ..._callers.map((c) {
                    final isSelected = _selectedCaller == c['name'];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: palette.surfaceCard.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [palette.cardShadow],
                        border: Border.all(
                          color: isSelected ? palette.primaryAccent : palette.cardBorder,
                          width: 1.5,
                        ),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        leading: CircleAvatar(
                          backgroundColor: isSelected ? palette.primaryAccent : palette.bgPrimary,
                          child: Text(
                            c['name']![0],
                            style: TextStyle(
                              color: isSelected ? Colors.white : palette.textTitle,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(
                          c['name']!,
                          style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, color: palette.textTitle),
                        ),
                        subtitle: Text(
                          '${c['role']} • ${c['phone']}',
                          style: GoogleFonts.urbanist(color: palette.textMuted, fontSize: 13),
                        ),
                        trailing: isSelected ? Icon(Icons.check_circle, color: palette.primaryAccent) : null,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedCaller = c['name']!);
                        },
                      ),
                    );
                  }),

                  const SizedBox(height: 20),

                  // Ringtone Selection & Preview
                  Text(
                    '🎵 Ringtone Tone & Sound',
                    style: GoogleFonts.urbanist(fontSize: 15, fontWeight: FontWeight.w800, color: palette.textTitle),
                  ),
                  const SizedBox(height: 10),
                  ValueListenableBuilder<String?>(
                    valueListenable: RingtoneAudioService.playingRingtoneNotifier,
                    builder: (context, playingTone, _) {
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: palette.surfaceCard.withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [palette.cardShadow],
                          border: Border.all(color: palette.cardBorder),
                        ),
                        child: Column(
                          children: RingtoneAudioService.availableRingtones.map((tone) {
                            final isSelected = _selectedRingtone == tone;
                            final isPlaying = playingTone == tone;

                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: isSelected ? palette.primaryAccent.withValues(alpha: 0.08) : Colors.transparent,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isSelected ? palette.primaryAccent : Colors.transparent,
                                  width: 1.2,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Radio<String>(
                                    value: tone,
                                    groupValue: _selectedRingtone,
                                    activeColor: palette.primaryAccent,
                                    onChanged: (val) {
                                      if (val != null) {
                                        HapticFeedback.selectionClick();
                                        setState(() => _selectedRingtone = val);
                                        final s = CalibrationSettingsService().settings;
                                        CalibrationSettingsService().updateSettings(s.copyWith(fakeCallRingtone: val));
                                      }
                                    },
                                  ),
                                  Expanded(
                                    child: Text(
                                      tone,
                                      style: GoogleFonts.urbanist(
                                        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                        fontSize: 13.5,
                                        color: isSelected ? palette.primaryAccent : palette.textTitle,
                                      ),
                                    ),
                                  ),
                                  if (tone != 'Silent / Vibrate Only')
                                    IconButton(
                                      icon: Icon(
                                        isPlaying ? Icons.stop_circle_rounded : Icons.play_circle_fill_rounded,
                                        color: isPlaying ? const Color(0xFFD32F2F) : palette.primaryAccent,
                                        size: 28,
                                      ),
                                      tooltip: isPlaying ? 'Stop Ringtone' : 'Listen Preview',
                                      onPressed: () {
                                        HapticFeedback.selectionClick();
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
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 20),

                  // Delay Trigger
                  Text(
                    'Trigger Timing',
                    style: GoogleFonts.urbanist(fontSize: 15, fontWeight: FontWeight.w800, color: palette.textTitle),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _buildDelayOption('Instant', 0),
                      const SizedBox(width: 8),
                      _buildDelayOption('15s', 15),
                      const SizedBox(width: 8),
                      _buildDelayOption('30s', 30),
                      const SizedBox(width: 8),
                      _buildDelayOption('60s', 60),
                    ],
                  ),

                  const SizedBox(height: 32),

                  // Trigger Button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: palette.primaryAccent,
                        elevation: 0,
                        shadowColor: palette.primaryAccent.withValues(alpha: 0.3),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                      ),
                      icon: const Icon(Icons.phone_in_talk, color: Colors.white),
                      label: Text(
                        'TRIGGER CALL SIMULATION',
                        style: GoogleFonts.urbanist(color: Colors.white, fontWeight: FontWeight.w800, letterSpacing: 0.5),
                      ),
                      onPressed: _triggerCall,
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDelayOption(String label, int seconds) {
    final isSelected = _delaySeconds == seconds;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _delaySeconds = seconds);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isSelected ? palette.primaryAccent : palette.surfaceCard,
            borderRadius: BorderRadius.circular(50),
            boxShadow: [palette.cardShadow],
            border: Border.all(color: isSelected ? palette.primaryAccent : palette.cardBorder),
          ),
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.urbanist(
                color: isSelected ? Colors.white : palette.textTitle,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIncomingCallView() {
    final caller = _callers.firstWhere((c) => c['name'] == _selectedCaller);

    return Scaffold(
      backgroundColor: const Color(0xFF07090E),
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const SizedBox(height: 40),
            Column(
              children: [
                Text(
                  _isCallAnswered ? _formatDuration(_callDurationSeconds) : 'Incoming call...',
                  style: GoogleFonts.urbanist(color: Colors.white70, fontSize: 16),
                ),
                const SizedBox(height: 8),
                if (!_isCallAnswered)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryPink(context).withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.music_note_rounded, color: Colors.white, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          _selectedRingtone,
                          style: GoogleFonts.urbanist(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 20),
                CircleAvatar(
                  radius: 54,
                  backgroundColor: AppTheme.primaryPink(context),
                  child: Text(
                    caller['name']![0],
                    style: const TextStyle(fontSize: 44, color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  caller['name']!,
                  style: GoogleFonts.urbanist(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  caller['phone']!,
                  style: GoogleFonts.urbanist(color: Colors.white54, fontSize: 14),
                ),
              ],
            ),

            Padding(
              padding: const EdgeInsets.only(bottom: 60, left: 40, right: 40),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    children: [
                      FloatingActionButton(
                        heroTag: 'decline',
                        backgroundColor: AppTheme.crimsonAlert,
                        onPressed: _endCall,
                        child: const Icon(Icons.call_end, color: Colors.white),
                      ),
                      const SizedBox(height: 10),
                      Text('Decline', style: GoogleFonts.urbanist(color: Colors.white70)),
                    ],
                  ),
                  if (!_isCallAnswered)
                    Column(
                      children: [
                        FloatingActionButton(
                          heroTag: 'accept',
                          backgroundColor: const Color(0xFF4CD964),
                          onPressed: _answerCall,
                          child: const Icon(Icons.phone, color: Colors.white),
                        ),
                        const SizedBox(height: 10),
                        Text('Accept', style: GoogleFonts.urbanist(color: Colors.white70)),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
