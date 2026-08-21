import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_theme_provider.dart';

class AppTheme {
  // Dynamic colors from AppThemeProvider
  static Color bgLight(BuildContext context) => AppThemeProvider.of(context).bgPrimary;
  static Color surfaceWhite(BuildContext context) => AppThemeProvider.of(context).surfaceCard;
  static Color primaryPink(BuildContext context) => AppThemeProvider.of(context).primaryAccent;
  static Color primaryPinkDark(BuildContext context) => AppThemeProvider.of(context).secondaryAccent;
  static Color textDark(BuildContext context) => AppThemeProvider.of(context).textTitle;
  static Color textMuted(BuildContext context) => AppThemeProvider.of(context).textMuted;
  static Color textLight(BuildContext context) => AppThemeProvider.of(context).textBody;
  
  static const Color neonTeal = Color(0xFF00B4D8);
  static const Color successGreen = Color(0xFF2EC4B6);
  static const Color warningOrange = Color(0xFFFF9F1C);
  static const Color crimsonAlert = Color(0xFFE63946);

  static LinearGradient primaryGradient(BuildContext context) => LinearGradient(
    colors: [primaryPink(context), primaryPinkDark(context)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient softPillGradient(BuildContext context) => LinearGradient(
    colors: [bgLight(context), surfaceWhite(context)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static BoxShadow shadowPink(BuildContext context) => AppThemeProvider.of(context).cardShadow;
  static BoxShadow shadowSoft(BuildContext context) => AppThemeProvider.of(context).cardShadow;

  static const BorderRadius radiusCard = BorderRadius.all(Radius.circular(32));
  static const BorderRadius radiusPill = BorderRadius.all(Radius.circular(50));

  static ThemeData lightTheme(BuildContext context) {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: bgLight(context),
      primaryColor: primaryPink(context),
      colorScheme: ColorScheme.light(
        primary: primaryPink(context),
        secondary: primaryPinkDark(context),
        surface: surfaceWhite(context),
        background: bgLight(context),
        error: crimsonAlert,
      ),
      textTheme: GoogleFonts.urbanistTextTheme().apply(
        bodyColor: textDark(context),
        displayColor: textDark(context),
      ),
      cardTheme: CardThemeData(
        color: surfaceWhite(context),
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: radiusCard),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: bgLight(context),
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.urbanist(
          color: textDark(context),
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        iconTheme: IconThemeData(color: textDark(context)),
      ),
    );
  }
}
