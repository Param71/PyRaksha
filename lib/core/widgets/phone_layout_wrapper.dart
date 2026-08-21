import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme_provider.dart';

/// A responsive wrapper that renders the app inside a sleek, realistic mobile phone frame
/// on desktop/wide screens (with PyRaksha logo2 branding), and renders full-screen on mobile devices.
class PhoneLayoutWrapper extends StatelessWidget {
  final Widget child;

  const PhoneLayoutWrapper({super.key, required this.child});

  static const double kMaxMobileWidth = 520.0;
  static const double kPhoneTargetWidth = 400.0;
  static const double kPhoneTargetHeight = 844.0; // iPhone 14/15 aspect ratio
  static const double kCornerRadius = 38.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final screenHeight = constraints.maxHeight;

        // On mobile devices or narrow windows, render native full screen
        if (screenWidth <= kMaxMobileWidth) {
          return child;
        }

        // On wide screens (Desktop / Web / Tablet), wrap in realistic Phone Simulator
        final palette = AppThemeProvider.of(context);
        final isDark = Theme.of(context).brightness == Brightness.dark;

        final phoneWidth = min(kPhoneTargetWidth, screenWidth - 60.0);
        final phoneHeight = min(kPhoneTargetHeight, screenHeight - 60.0);

        return Scaffold(
          body: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? const [
                        Color(0xFF0F060A),
                        Color(0xFF1B0B13),
                        Color(0xFF0D0509),
                      ]
                    : const [
                        Color(0xFFFFF0F5),
                        Color(0xFFFDE8F0),
                        Color(0xFFF9DCED),
                      ],
              ),
            ),
            child: Stack(
              children: [
                // Ambient backdrop circles
                Positioned(
                  top: -100,
                  left: -100,
                  child: Container(
                    width: 380,
                    height: 380,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFD81B60).withValues(alpha: isDark ? 0.08 : 0.12),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -120,
                  right: -120,
                  child: Container(
                    width: 440,
                    height: 440,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFC21450).withValues(alpha: isDark ? 0.06 : 0.10),
                    ),
                  ),
                ),

                // Main centered layout
                SafeArea(
                  child: Center(
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 20.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Desktop Branding Header with Logo2
                            _buildDesktopHeader(context, isDark, palette),
                            const SizedBox(height: 18),

                            // Phone Chassis
                            _buildPhoneChassis(phoneWidth, phoneHeight, isDark),
                            const SizedBox(height: 14),

                            // Desktop Footer status
                            _buildDesktopFooter(isDark),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDesktopHeader(BuildContext context, bool isDark, dynamic palette) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 580),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E0E17).withValues(alpha: 0.85) : Colors.white.withValues(alpha: 0.90),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFD81B60).withValues(alpha: 0.18),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFD81B60).withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Logo2 Image in phone layout
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset(
              'assets/logos/logo2.png',
              width: 38,
              height: 38,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.shield_rounded,
                color: Color(0xFFD81B60),
                size: 32,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Text(
                    'PyRaksha',
                    style: GoogleFonts.urbanist(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: isDark ? const Color(0xFFFFF0F5) : const Color(0xFF4A1528),
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFD81B60), Color(0xFFC21450)],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'ACTIVE',
                      style: GoogleFonts.urbanist(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                'Women Safety & AI Emergency Network',
                style: GoogleFonts.urbanist(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: isDark ? const Color(0xFFC49CAE) : const Color(0xFF8A6070),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPhoneChassis(double width, double height, bool isDark) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F070C) : const Color(0xFFFAF2F5),
        borderRadius: BorderRadius.circular(kCornerRadius + 6),
        border: Border.all(
          color: isDark ? const Color(0xFF2A1521) : const Color(0xFF261D22),
          width: 10.0,
        ),
        boxShadow: [
          // Ambient colored glow
          BoxShadow(
            color: const Color(0xFFD81B60).withValues(alpha: 0.22),
            blurRadius: 36,
            spreadRadius: 2,
            offset: const Offset(0, 10),
          ),
          // Deep drop shadow
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(kCornerRadius - 4),
        child: Stack(
          children: [
            // Embedded Flutter App
            Positioned.fill(child: child),

            // Dynamic Island / Speaker Pill at the top
            Align(
              alignment: Alignment.topCenter,
              child: IgnorePointer(
                child: Container(
                  margin: const EdgeInsets.only(top: 8),
                  width: 110,
                  height: 22,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.90),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Camera dot
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFF1C2733),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Sensor slit
                      Container(
                        width: 24,
                        height: 3.5,
                        decoration: BoxDecoration(
                          color: const Color(0xFF222B35),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDesktopFooter(bool isDark) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.touch_app_rounded,
          size: 14,
          color: isDark ? const Color(0xFF8A6070) : const Color(0xFFB08294),
        ),
        const SizedBox(width: 6),
        Text(
          'Mobile Viewport (390×844) • Fully Interactive',
          style: GoogleFonts.urbanist(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: isDark ? const Color(0xFF8A6070) : const Color(0xFFB08294),
          ),
        ),
      ],
    );
  }
}
