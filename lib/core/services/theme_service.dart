import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Available aesthetic theme modes for PyRaksha
enum AppThemeMode {
  blushRose,    // 1. Classic Light (Soft Blush Pink & Magenta)
  warmClay,     // 2. Warm Cream & Clay (Oatmeal, Terracotta & Ceramic) [theme2.png]
  obsidianDark, // 3. Midnight Obsidian Dark (Obsidian Black, Neon Crimson & Cyber Slate) [theme 3- dark.png]
}

/// Dynamic theme palette tokens tailored for each theme
class AppThemePalette {
  final AppThemeMode mode;
  final String name;
  final String subtitle;
  final IconData icon;

  // Backgrounds & Surfaces
  final Color bgPrimary;
  final Color bgSecondary;
  final Color surfaceCard;
  final Color surfaceGlass;
  final Color surfacePill;
  final Color cardBorder;
  final BoxShadow cardShadow;

  // Typography Colors
  final Color textTitle;
  final Color textBody;
  final Color textMuted;

  // Brand & Emergency Accents
  final LinearGradient sosGradient;
  final Color sosGlow;
  final Color primaryAccent;
  final Color secondaryAccent;

  // Bento Block Colors
  final Color needHelpBg;
  final Color needHelpIconBg;
  final Color needHelpIconColor;

  final Color stealthBg;
  final Color stealthIconBg;
  final Color stealthIconColor;

  final Color transitBg;
  final Color transitIconBg;
  final Color transitIconColor;
  final Color transitPillBg;
  final Color transitPillText;

  final Color audioVaultBg;
  final Color audioVaultIconBg;
  final Color audioVaultIconColor;

  final Color legalGuideBg;
  final Color legalGuideIconBg;
  final Color legalGuideIconColor;
  final Color legalGuidePillBg;
  final Color legalGuidePillText;

  // Map Colors
  final Color mapBackground;
  final Color mapGridLine;
  final Color mapCardBg;
  final Color mapHeaderPill;

  // Dock Colors
  final Color bottomDockBg;
  final Color bottomDockBorder;
  final Color dockActiveBg;
  final Color dockActiveText;
  final Color dockInactiveText;

  // Background Animation Gradient Stops
  final List<Color> bgGradientColors;
  final Color heartParticleColor;

  const AppThemePalette({
    required this.mode,
    required this.name,
    required this.subtitle,
    required this.icon,
    required this.bgPrimary,
    required this.bgSecondary,
    required this.surfaceCard,
    required this.surfaceGlass,
    required this.surfacePill,
    required this.cardBorder,
    required this.cardShadow,
    required this.textTitle,
    required this.textBody,
    required this.textMuted,
    required this.sosGradient,
    required this.sosGlow,
    required this.primaryAccent,
    required this.secondaryAccent,
    required this.needHelpBg,
    required this.needHelpIconBg,
    required this.needHelpIconColor,
    required this.stealthBg,
    required this.stealthIconBg,
    required this.stealthIconColor,
    required this.transitBg,
    required this.transitIconBg,
    required this.transitIconColor,
    required this.transitPillBg,
    required this.transitPillText,
    required this.audioVaultBg,
    required this.audioVaultIconBg,
    required this.audioVaultIconColor,
    required this.legalGuideBg,
    required this.legalGuideIconBg,
    required this.legalGuideIconColor,
    required this.legalGuidePillBg,
    required this.legalGuidePillText,
    required this.mapBackground,
    required this.mapGridLine,
    required this.mapCardBg,
    required this.mapHeaderPill,
    required this.bottomDockBg,
    required this.bottomDockBorder,
    required this.dockActiveBg,
    required this.dockActiveText,
    required this.dockInactiveText,
    required this.bgGradientColors,
    required this.heartParticleColor,
  });

  bool get isDark => mode == AppThemeMode.obsidianDark;
}

enum AppFontSize {
  small,
  normal,
  large,
  extraLarge,
}

enum AppDisplayDensity {
  compact,
  comfortable,
  expanded,
}

/// Singleton managing dynamic theme selection, font scale & persistence
class ThemeService {
  static final ThemeService _instance = ThemeService._internal();
  factory ThemeService() => _instance;
  ThemeService._internal();

  static const String _storageKey = 'pyraksha_active_theme_mode_v2';
  static const String _fontSizeKey = 'pyraksha_active_font_size_v1';
  static const String _densityKey = 'pyraksha_active_display_density_v1';

  final ValueNotifier<AppThemeMode> themeModeNotifier =
      ValueNotifier<AppThemeMode>(AppThemeMode.blushRose);

  final ValueNotifier<AppFontSize> fontSizeNotifier =
      ValueNotifier<AppFontSize>(AppFontSize.normal);

  final ValueNotifier<AppDisplayDensity> displayDensityNotifier =
      ValueNotifier<AppDisplayDensity>(AppDisplayDensity.comfortable);

  AppThemeMode get currentMode => themeModeNotifier.value;
  AppThemePalette get palette => getPalette(currentMode);
  AppFontSize get currentFontSize => fontSizeNotifier.value;
  AppDisplayDensity get currentDensity => displayDensityNotifier.value;

  double get fontScaleFactor {
    switch (currentFontSize) {
      case AppFontSize.small:
        return 0.88;
      case AppFontSize.normal:
        return 1.0;
      case AppFontSize.large:
        return 1.15;
      case AppFontSize.extraLarge:
        return 1.30;
    }
  }

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? saved = prefs.getString(_storageKey);
      if (saved != null) {
        if (saved == 'warmClay') {
          themeModeNotifier.value = AppThemeMode.warmClay;
        } else if (saved == 'obsidianDark') {
          themeModeNotifier.value = AppThemeMode.obsidianDark;
        } else {
          themeModeNotifier.value = AppThemeMode.blushRose;
        }
      }

      final String? savedFont = prefs.getString(_fontSizeKey);
      if (savedFont != null) {
        fontSizeNotifier.value = AppFontSize.values.firstWhere(
          (f) => f.name == savedFont,
          orElse: () => AppFontSize.normal,
        );
      }

      final String? savedDensity = prefs.getString(_densityKey);
      if (savedDensity != null) {
        displayDensityNotifier.value = AppDisplayDensity.values.firstWhere(
          (d) => d.name == savedDensity,
          orElse: () => AppDisplayDensity.comfortable,
        );
      }
    } catch (e) {
      debugPrint('[ThemeService] Init error: $e');
    }
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    themeModeNotifier.value = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, mode.name);
    } catch (e) {
      debugPrint('[ThemeService] Persist error: $e');
    }
  }

  Future<void> setFontSize(AppFontSize size) async {
    fontSizeNotifier.value = size;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_fontSizeKey, size.name);
    } catch (e) {
      debugPrint('[ThemeService] Font persist error: $e');
    }
  }

  Future<void> setDisplayDensity(AppDisplayDensity density) async {
    displayDensityNotifier.value = density;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_densityKey, density.name);
    } catch (e) {
      debugPrint('[ThemeService] Density persist error: $e');
    }
  }

  static AppThemePalette getPalette(AppThemeMode mode) {
    switch (mode) {
      // -------------------------------------------------------------
      // 1. THEME 1: BLUSH ROSE (Classic Light)
      // -------------------------------------------------------------
      case AppThemeMode.blushRose:
        return const AppThemePalette(
          mode: AppThemeMode.blushRose,
          name: 'Blush Rose',
          subtitle: 'Soft pastel pink, pearl blush & vibrant magenta',
          icon: Icons.favorite_rounded,
          bgPrimary: Color(0xFFFDF4F7),
          bgSecondary: Color(0xFFFFF0F5),
          surfaceCard: Color(0xFFFFFFFF),
          surfaceGlass: Color(0xF2FFFFFF),
          surfacePill: Color(0xFFFFFFFF),
          cardBorder: Color(0xFFFCE4EC),
          cardShadow: BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
          textTitle: Color(0xFF2D1E2F),
          textBody: Color(0xFF4A1528),
          textMuted: Color(0xFF8A6070),
          sosGradient: LinearGradient(
            colors: [Color(0xFFEE2A7B), Color(0xFFD81B60)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          sosGlow: Color(0xFFEE2A7B),
          primaryAccent: Color(0xFFEE2A7B),
          secondaryAccent: Color(0xFFFF9671),
          // Bento Blocks
          needHelpBg: Color(0xFFE8F4FD),
          needHelpIconBg: Color(0xFFD0E8FB),
          needHelpIconColor: Color(0xFF00B4D8),
          stealthBg: Color(0xFFF9F5F0),
          stealthIconBg: Color(0xFFEDE3D5),
          stealthIconColor: Color(0xFF8D6E63),
          transitBg: Color(0xFFF0FDF4),
          transitIconBg: Color(0xFFDCFCE7),
          transitIconColor: Color(0xFF16A34A),
          transitPillBg: Color(0xFFDCFCE7),
          transitPillText: Color(0xFF15803D),
          audioVaultBg: Color(0xFFFBF4FF),
          audioVaultIconBg: Color(0xFFF3E5F5),
          audioVaultIconColor: Color(0xFF845EC2),
          legalGuideBg: Color(0xFFFFF4EB),
          legalGuideIconBg: Color(0xFFFFE8D6),
          legalGuideIconColor: Color(0xFFFF9671),
          legalGuidePillBg: Color(0xFFFFE8D6),
          legalGuidePillText: Color(0xFFC05621),
          // Map
          mapBackground: Color(0xFFFFF9F9),
          mapGridLine: Color(0xFFF8E3E8),
          mapCardBg: Color(0xFFFFFFFF),
          mapHeaderPill: Color(0xFFFFFFFF),
          // Bottom Dock
          bottomDockBg: Color(0xFFFFFFFF),
          bottomDockBorder: Color(0xFFFCE4EC),
          dockActiveBg: Color(0xFFFFEBF0),
          dockActiveText: Color(0xFFEE2A7B),
          dockInactiveText: Color(0xFF8A6070),
          // Background
          bgGradientColors: [
            Color(0xFFFFF0F5),
            Color(0xFFFDF4F7),
            Color(0xFFFCE4EC),
            Color(0xFFFFFFFF),
          ],
          heartParticleColor: Color(0xFFFF6F91),
        );

      // -------------------------------------------------------------
      // 2. THEME 2: WARM CLAY & CREAM (Oatmeal, Terracotta & Ceramic) [theme2.png]
      // -------------------------------------------------------------
      case AppThemeMode.warmClay:
        return const AppThemePalette(
          mode: AppThemeMode.warmClay,
          name: 'Warm Clay',
          subtitle: 'Muted ceramic cream, salmon terracotta & soft sand',
          icon: Icons.wb_sunny_rounded,
          bgPrimary: Color(0xFFF6F0E8),
          bgSecondary: Color(0xFFEFE7DC),
          surfaceCard: Color(0xFFFAF6F0),
          surfaceGlass: Color(0xF5FAF6F0),
          surfacePill: Color(0xFFFAF6F0),
          cardBorder: Color(0xFFE8DFD3),
          cardShadow: BoxShadow(
            color: Color(0x147A6B5D),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
          textTitle: Color(0xFF332B25),
          textBody: Color(0xFF423830),
          textMuted: Color(0xFF7A7067),
          sosGradient: LinearGradient(
            colors: [Color(0xFFF5A396), Color(0xFFE58B7E)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          sosGlow: Color(0xFFF5A396),
          primaryAccent: Color(0xFFE07A5F),
          secondaryAccent: Color(0xFFD4A373),
          // Bento Blocks (Matching theme2.png)
          needHelpBg: Color(0xFFEBF1F7),
          needHelpIconBg: Color(0xFFD7E5F2),
          needHelpIconColor: Color(0xFF5B82A6),
          stealthBg: Color(0xFFFAF6F0),
          stealthIconBg: Color(0xFFEFE9E0),
          stealthIconColor: Color(0xFF9E8472),
          transitBg: Color(0xFFFAF6F0),
          transitIconBg: Color(0xFFE5F0FA),
          transitIconColor: Color(0xFF6B9AC4),
          transitPillBg: Color(0xFFDDEBFA),
          transitPillText: Color(0xFF4A7C59),
          audioVaultBg: Color(0xFFFAF6F0),
          audioVaultIconBg: Color(0xFFEFE9F7),
          audioVaultIconColor: Color(0xFF9D84B7),
          legalGuideBg: Color(0xFFFAF6F0),
          legalGuideIconBg: Color(0xFFF5E3E3),
          legalGuideIconColor: Color(0xFFC47B7B),
          legalGuidePillBg: Color(0xFFF5E5E5),
          legalGuidePillText: Color(0xFF964B4B),
          // Map (Warm aesthetic matching theme2.png)
          mapBackground: Color(0xFFFAF6F0),
          mapGridLine: Color(0xFFE5DCD0),
          mapCardBg: Color(0xFFFAF6F0),
          mapHeaderPill: Color(0xFFFAF6F0),
          // Bottom Dock
          bottomDockBg: Color(0xFFFAF6F0),
          bottomDockBorder: Color(0xFFE5DDD0),
          dockActiveBg: Color(0xFFF7D2CB),
          dockActiveText: Color(0xFF9A4839),
          dockInactiveText: Color(0xFF7A7067),
          // Background
          bgGradientColors: [
            Color(0xFFF6F0E8),
            Color(0xFFF4ECE2),
            Color(0xFFEDE4D7),
            Color(0xFFFAF6F0),
          ],
          heartParticleColor: Color(0xFFE58B7E),
        );

      // -------------------------------------------------------------
      // 3. THEME 3: MIDNIGHT OBSIDIAN DARK (Cyber Rose & Charcoal) [theme 3- dark.png]
      // -------------------------------------------------------------
      case AppThemeMode.obsidianDark:
        return const AppThemePalette(
          mode: AppThemeMode.obsidianDark,
          name: 'Obsidian Dark',
          subtitle: 'Deep charcoal black, glowing crimson & slate navy',
          icon: Icons.dark_mode_rounded,
          bgPrimary: Color(0xFF111216),
          bgSecondary: Color(0xFF16171D),
          surfaceCard: Color(0xFF1C1E26),
          surfaceGlass: Color(0xF21C1E26),
          surfacePill: Color(0xFF222530),
          cardBorder: Color(0xFF2B2E3C),
          cardShadow: BoxShadow(
            color: Color(0x60000000),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
          textTitle: Color(0xFFFFFFFF),
          textBody: Color(0xFFF0F2F8),
          textMuted: Color(0xFF9EA3B5),
          sosGradient: LinearGradient(
            colors: [Color(0xFFD81B60), Color(0xFF880E4F)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          sosGlow: Color(0xFFFF2A6D),
          primaryAccent: Color(0xFFFF2A6D),
          secondaryAccent: Color(0xFF00F0FF),
          // Bento Blocks (Matching theme 3- dark.png)
          needHelpBg: Color(0xFF141E30),
          needHelpIconBg: Color(0xFF1B2A47),
          needHelpIconColor: Color(0xFF4A90E2),
          stealthBg: Color(0xFF1C1E26),
          stealthIconBg: Color(0xFF252834),
          stealthIconColor: Color(0xFFC0C5D8),
          transitBg: Color(0xFF1C1E26),
          transitIconBg: Color(0xFF152A38),
          transitIconColor: Color(0xFF00D2D3),
          transitPillBg: Color(0xFF0D3349),
          transitPillText: Color(0xFF54A0FF),
          audioVaultBg: Color(0xFF1C1E26),
          audioVaultIconBg: Color(0xFF2A1C3C),
          audioVaultIconColor: Color(0xFFB088F9),
          legalGuideBg: Color(0xFF1C1E26),
          legalGuideIconBg: Color(0xFF381F26),
          legalGuideIconColor: Color(0xFFFF6B81),
          legalGuidePillBg: Color(0xFF4A2028),
          legalGuidePillText: Color(0xFFFF7675),
          // Map (Dark radar matching theme 3- dark.png)
          mapBackground: Color(0xFF14161E),
          mapGridLine: Color(0xFF222634),
          mapCardBg: Color(0xFF1C1E26),
          mapHeaderPill: Color(0xFF1E212B),
          // Bottom Dock
          bottomDockBg: Color(0xFF161820),
          bottomDockBorder: Color(0xFF2A2D3A),
          dockActiveBg: Color(0xFFD81B60),
          dockActiveText: Color(0xFFFFFFFF),
          dockInactiveText: Color(0xFF9EA3B5),
          // Background
          bgGradientColors: [
            Color(0xFF111216),
            Color(0xFF16171D),
            Color(0xFF1C1E26),
            Color(0xFF111216),
          ],
          heartParticleColor: Color(0xFFFF2A6D),
        );
    }
  }
}
