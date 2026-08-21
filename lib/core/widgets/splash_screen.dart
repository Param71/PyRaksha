import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import 'pyraksha_logo.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgLight(context),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.primaryPink(context).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: PyRakshaLogo(size: 80, color: AppTheme.primaryPink(context)),
            ),
            const SizedBox(height: 24),
            Text(
              'PyRaksha',
              style: GoogleFonts.urbanist(
                fontSize: 36,
                fontWeight: FontWeight.w900,
                color: AppTheme.textDark(context),
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Women\'s Safety Companion',
              style: GoogleFonts.urbanist(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.textMuted(context),
              ),
            ),
            const SizedBox(height: 48),
            SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryPink(context)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
