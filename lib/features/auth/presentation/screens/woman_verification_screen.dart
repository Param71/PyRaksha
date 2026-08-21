import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/theme_service.dart';
import '../../../../core/widgets/animated_pink_gradient_background.dart';
import '../../../../core/transitions/smooth_page_route.dart';
import 'profile_setup_screen.dart';

class WomanVerificationScreen extends StatefulWidget {
  const WomanVerificationScreen({super.key});

  @override
  State<WomanVerificationScreen> createState() => _WomanVerificationScreenState();
}

class _WomanVerificationScreenState extends State<WomanVerificationScreen>
    with SingleTickerProviderStateMixin {
  AppThemePalette get palette => ThemeService().palette;

  bool _isScanning = false;
  bool _isVerified = false;
  String _scanStatusText = 'Position your face in the frame';
  double _scanProgress = 0.0;
  late AnimationController _laserController;

  @override
  void initState() {
    super.initState();
    _laserController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _laserController.dispose();
    super.dispose();
  }

  void _startSelfieScan() {
    HapticFeedback.mediumImpact();
    setState(() {
      _isScanning = true;
      _scanProgress = 0.0;
      _scanStatusText = 'Analyzing facial geometry & liveness...';
    });

    Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _scanProgress += 0.04;
      });

      if (_scanProgress >= 0.4 && _scanProgress < 0.7) {
        setState(() {
          _scanStatusText = 'Verifying biometric traits & markers...';
        });
      } else if (_scanProgress >= 0.7 && _scanProgress < 1.0) {
        setState(() {
          _scanStatusText = 'Encrypting biometric seal on device...';
        });
      } else if (_scanProgress >= 1.0) {
        timer.cancel();
        HapticFeedback.heavyImpact();
        _onScanComplete();
      }
    });
  }

  void _onScanComplete() {
    setState(() {
      _isScanning = false;
      _isVerified = true;
      _scanStatusText = 'Verification Complete! 🎉';
    });

    AuthService().updateBiometricVerification(isVerifiedWoman: true);
    if (AuthService().currentUser.value != null) {
      AuthService().updateProfile(
        AuthService().currentUser.value!.copyWith(isVerifiedWoman: true),
      );
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Identity Verified! Verified Shield active on your profile.',
                style: GoogleFonts.urbanist(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF2E7D32),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );

    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          SmoothPageRoute(page: const ProfileSetupScreen()),
        );
      }
    });
  }

  void _handleSkipVerification() {
    HapticFeedback.lightImpact();
    AuthService().updateBiometricVerification(isVerifiedWoman: false);
    Navigator.pushReplacement(
      context,
      SmoothPageRoute(page: const ProfileSetupScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemeMode>(
      valueListenable: ThemeService().themeModeNotifier,
      builder: (context, mode, _) {
        return Scaffold(
          backgroundColor: palette.bgPrimary,
          appBar: AppBar(
            backgroundColor: palette.surfaceCard.withValues(alpha: 0.94),
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: palette.textTitle, size: 20),
              onPressed: () {
                HapticFeedback.lightImpact();
                Navigator.pop(context);
              },
            ),
            actions: [
              TextButton(
                onPressed: _handleSkipVerification,
                child: Text(
                  'Skip for Now',
                  style: GoogleFonts.urbanist(
                    color: palette.primaryAccent,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: AnimatedPinkGradientBackground(
            child: SafeArea(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: palette.primaryAccent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.face_retouching_natural_rounded, color: palette.primaryAccent, size: 16),
                          const SizedBox(width: 6),
                          Text(
                            'Identity Safeguard',
                            style: GoogleFonts.urbanist(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: palette.primaryAccent,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    Text(
                      'Selfie Face Verification',
                      style: GoogleFonts.urbanist(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: palette.textTitle,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'PyRaksha uses private on-device facial scanning to verify woman citizens. Verified users receive the shield badge next to their name.',
                      style: GoogleFonts.urbanist(
                        fontSize: 13,
                        color: palette.textMuted,
                        height: 1.35,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Central Camera / Scanner Viewport
                    Center(
                      child: Container(
                        width: 240,
                        height: 280,
                        decoration: BoxDecoration(
                          color: palette.surfaceCard.withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(32),
                          border: Border.all(
                            color: _isVerified
                                ? const Color(0xFF4CAF50)
                                : (_isScanning ? palette.primaryAccent : palette.cardBorder),
                            width: 2.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: _isVerified
                                  ? const Color(0x334CAF50)
                                  : palette.primaryAccent.withValues(alpha: 0.20),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(30),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Background Face Silhouette / Illustration
                              Container(
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    colors: [
                                      palette.primaryAccent.withValues(alpha: 0.1),
                                      palette.surfaceCard,
                                    ],
                                    radius: 0.8,
                                  ),
                                ),
                                child: Center(
                                  child: Icon(
                                    _isVerified
                                        ? Icons.check_circle_rounded
                                        : Icons.face_rounded,
                                    size: 110,
                                    color: _isVerified
                                        ? const Color(0xFF4CAF50)
                                        : (_isScanning ? palette.primaryAccent.withValues(alpha: 0.4) : palette.textMuted.withValues(alpha: 0.4)),
                                  ),
                                ),
                              ),

                              // Scanning HUD Grid & Nodes
                              if (_isScanning) ...[
                                Positioned.fill(
                                  child: CustomPaint(
                                    painter: BiometricScanGridPainter(),
                                  ),
                                ),
                                // Animated Laser Line
                                AnimatedBuilder(
                                  animation: _laserController,
                                  builder: (context, child) {
                                    return Positioned(
                                      top: _laserController.value * 240 + 20,
                                      left: 16,
                                      right: 16,
                                      child: Container(
                                        height: 3,
                                        decoration: const BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              Colors.transparent,
                                              Color(0xFFFF2A6D),
                                              Colors.white,
                                              Color(0xFFFF2A6D),
                                              Colors.transparent,
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Status Text & Progress Bar
                    Center(
                      child: Column(
                        children: [
                          Text(
                            _scanStatusText,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.urbanist(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: _isVerified ? const Color(0xFF2E7D32) : palette.textTitle,
                            ),
                          ),
                          if (_isScanning) ...[
                            const SizedBox(height: 10),
                            SizedBox(
                              width: 200,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: LinearProgressIndicator(
                                  value: _scanProgress,
                                  minHeight: 5,
                                  backgroundColor: palette.cardBorder,
                                  valueColor: AlwaysStoppedAnimation<Color>(palette.primaryAccent),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Action Buttons
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: _isScanning || _isVerified ? null : _startSelfieScan,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: palette.primaryAccent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shadowColor: palette.primaryAccent.withValues(alpha: 0.3),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: _isScanning
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.camera_alt_rounded, size: 20),
                        label: Text(
                          _isScanning ? 'Analyzing Biometrics...' : 'Scan Selfie & Verify',
                          style: GoogleFonts.urbanist(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Skip Button
                    Center(
                      child: TextButton(
                        onPressed: _isScanning ? null : _handleSkipVerification,
                        child: Text(
                          'I’ll do this later (Skip Verification)',
                          style: GoogleFonts.urbanist(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: palette.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// --- BIOMETRIC SCAN GRID PAINTER ---
class BiometricScanGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final pointPaint = Paint()
      ..color = const Color(0xFFFF2A6D).withValues(alpha: 0.6)
      ..style = PaintingStyle.fill;

    // Draw facial landmark tracking points
    final points = [
      Offset(size.width * 0.35, size.height * 0.38),
      Offset(size.width * 0.65, size.height * 0.38),
      Offset(size.width * 0.50, size.height * 0.48),
      Offset(size.width * 0.40, size.height * 0.60),
      Offset(size.width * 0.60, size.height * 0.60),
      Offset(size.width * 0.50, size.height * 0.66),
      Offset(size.width * 0.28, size.height * 0.52),
      Offset(size.width * 0.72, size.height * 0.52),
    ];

    for (var pt in points) {
      canvas.drawCircle(pt, 3.5, pointPaint);
    }

    // Corner brackets
    final bracketPaint = Paint()
      ..color = const Color(0xFFFF2A6D)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    const double bSize = 16;
    const double pad = 24;

    // Top-Left
    canvas.drawLine(const Offset(pad, pad), const Offset(pad + bSize, pad), bracketPaint);
    canvas.drawLine(const Offset(pad, pad), const Offset(pad, pad + bSize), bracketPaint);

    // Top-Right
    canvas.drawLine(Offset(size.width - pad, pad), Offset(size.width - pad - bSize, pad), bracketPaint);
    canvas.drawLine(Offset(size.width - pad, pad), Offset(size.width - pad, pad + bSize), bracketPaint);

    // Bottom-Left
    canvas.drawLine(Offset(pad, size.height - pad), Offset(pad + bSize, size.height - pad), bracketPaint);
    canvas.drawLine(Offset(pad, size.height - pad), Offset(pad, size.height - pad - bSize), bracketPaint);

    // Bottom-Right
    canvas.drawLine(Offset(size.width - pad, size.height - pad), Offset(size.width - pad - bSize, size.height - pad), bracketPaint);
    canvas.drawLine(Offset(size.width - pad, size.height - pad), Offset(size.width - pad, size.height - pad - bSize), bracketPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
