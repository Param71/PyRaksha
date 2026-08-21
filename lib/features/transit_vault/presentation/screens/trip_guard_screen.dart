import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/emergency_dispatch_service.dart';

class TripGuardScreen extends StatefulWidget {
  const TripGuardScreen({super.key});

  @override
  State<TripGuardScreen> createState() => _TripGuardScreenState();
}

class _TripGuardScreenState extends State<TripGuardScreen> {
  int _selectedMinutes = 15;
  bool _isTripActive = false;
  int _remainingSeconds = 0;
  Timer? _tripTimer;

  void _startTrip() {
    setState(() {
      _isTripActive = true;
      _remainingSeconds = _selectedMinutes * 60;
    });

    _tripTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        if (mounted) setState(() => _remainingSeconds--);
      } else {
        _onTripExpired();
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.primaryPinkDark(context),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Text(
          'Trip Guard Activated. Checking in periodically...',
          style: GoogleFonts.urbanist(fontWeight: FontWeight.w700, color: Colors.white),
        ),
      ),
    );
  }

  void _onTripExpired() {
    _tripTimer?.cancel();
    setState(() => _isTripActive = false);

    // Auto-trigger emergency SOS
    EmergencyDispatchService.executeEmergencySOS(
      triggerMethod: 'eta_timeout',
      customAddress: 'Trip Guard Timeout (User failed to check in on time)',
    );

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceWhite(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: AppTheme.crimsonAlert),
            const SizedBox(width: 8),
            Text('Trip Guard Timeout', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, color: AppTheme.textDark(context))),
          ],
        ),
        content: Text(
          'You did not check in before the ETA expired. Emergency SOS alerts have been dispatched.',
          style: GoogleFonts.urbanist(color: AppTheme.textMuted(context)),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryPink(context),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
            ),
            onPressed: () => Navigator.pop(ctx),
            child: Text('I AM SAFE NOW', style: GoogleFonts.urbanist(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _endTripSafely() {
    _tripTimer?.cancel();
    setState(() => _isTripActive = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.successGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Text(
          'Trip ended safely. You are protected!',
          style: GoogleFonts.urbanist(fontWeight: FontWeight.w700, color: Colors.white),
        ),
      ),
    );
  }

  String _formatTime(int totalSecs) {
    final mins = (totalSecs ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSecs % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  void dispose() {
    _tripTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgLight(context),
      appBar: AppBar(
        title: Text(
          'Trip Guard Watchdog',
          style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, color: AppTheme.textDark(context)),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppTheme.textDark(context)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.surfaceWhite(context),
                borderRadius: AppTheme.radiusCard,
                boxShadow: [AppTheme.shadowSoft(context)],
                border: Border.all(
                  color: _isTripActive ? AppTheme.primaryPink(context) : Colors.transparent,
                  width: 2,
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    _isTripActive ? Icons.directions_walk : Icons.timer_outlined,
                    size: 56,
                    color: _isTripActive ? AppTheme.primaryPink(context) : AppTheme.textMuted(context),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _isTripActive ? _formatTime(_remainingSeconds) : '$_selectedMinutes MINS',
                    style: GoogleFonts.urbanist(
                      fontSize: 44,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.textDark(context),
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isTripActive
                      ? 'Live Watchdog Active • Auto-Alerts if not checked in'
                      : 'Set estimated travel duration (e.g. Metro to Home)',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.urbanist(color: AppTheme.textMuted(context), fontSize: 13),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            if (!_isTripActive) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: Text('Select Travel Duration', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, color: AppTheme.textDark(context))),
              ),
              const SizedBox(height: 12),
              Row(
                children: [5, 15, 30, 45].map((m) {
                  final isSelected = _selectedMinutes == m;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedMinutes = m),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: isSelected ? AppTheme.primaryPink(context) : AppTheme.surfaceWhite(context),
                            borderRadius: BorderRadius.circular(50),
                            boxShadow: [AppTheme.shadowSoft(context)],
                          ),
                          child: Center(
                            child: Text(
                              '${m}m',
                              style: GoogleFonts.urbanist(
                                color: isSelected ? Colors.white : AppTheme.textDark(context),
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],

            const SizedBox(height: 36),

            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isTripActive ? AppTheme.successGreen : AppTheme.primaryPink(context),
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                ),
                icon: Icon(_isTripActive ? Icons.check_circle : Icons.play_arrow, color: Colors.white),
                label: Text(
                  _isTripActive ? 'I HAVE ARRIVED SAFELY' : 'START TRIP GUARD WATCHDOG',
                  style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: 0.5),
                ),
                onPressed: _isTripActive ? _endTripSafely : _startTrip,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
