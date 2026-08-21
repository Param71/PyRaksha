import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/transitions/smooth_page_route.dart';
import '../../../../core/models/user_profile.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/calibration_settings_service.dart';
import '../../../../core/services/biometric_lock_service.dart';
import '../../../../core/services/emergency_dispatch_service.dart';
import '../../../../core/services/theme_service.dart';
import '../../../../core/services/language_service.dart';
import '../../../../core/widgets/animated_pink_gradient_background.dart';
import '../../../discreet_safety/presentation/screens/control_room_screen.dart';
import '../../../emergency/presentation/screens/loved_ones_screen.dart';
import '../../../transit_vault/presentation/screens/black_box_vault_screen.dart';
import '../../../community_legal/presentation/screens/rights_resources_screen.dart';
import '../../../discreet_safety/presentation/screens/digital_shield_screen.dart';
import '../../../emergency/presentation/screens/sanctuary_directory_screen.dart';
import '../../../auth/presentation/screens/auth_screen.dart';
import '../../../guardian/presentation/screens/guardian_requests_screen.dart';
import 'active_sessions_screen.dart';
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // SOS & Dispatch
  bool _sirenSound = false;
  bool _strobeFlashlight = true;
  int _sosCountdownSeconds = 15;
  bool _powerButtonTripleTap = true;
  String _customCallNumber = '181';

  // Location & Geofencing
  bool _autoShareOnGeofenceExit = true;
  bool _batteryOptimization = true;

  // Privacy & Stealth
  bool _biometricSupported = false;
  late bool _biometricUnlock;

  @override
  void initState() {
    super.initState();
    _biometricUnlock = BiometricLockService().isBiometricEnabled;
    _checkBiometricSupport();
    _loadCustomCallNumber();
  }

  Future<void> _checkBiometricSupport() async {
    final supported = await BiometricLockService().canAuthenticateWithBiometrics();
    if (mounted) {
      setState(() => _biometricSupported = supported);
    }
  }

  Future<void> _loadCustomCallNumber() async {
    final num = await EmergencyDispatchService.getCustomCallNumber();
    if (mounted) {
      setState(() => _customCallNumber = num);
    }
  }

  @override
  Widget build(BuildContext context) {
    final calibSettings = CalibrationSettingsService().settings;
    final user = AuthService().currentUser.value;

    return ValueListenableBuilder<AppThemeMode>(
      valueListenable: ThemeService().themeModeNotifier,
      builder: (context, currentThemeMode, _) {
        final palette = ThemeService.getPalette(currentThemeMode);

        return ValueListenableBuilder<AppLanguage>(
          valueListenable: LanguageService().languageNotifier,
          builder: (context, currentLang, _) {
            final l = LanguageService();

            return Scaffold(
              backgroundColor: Colors.transparent,
              appBar: AppBar(
                backgroundColor: palette.surfaceCard.withValues(alpha: 0.94),
                elevation: 0,
                leading: IconButton(
                  icon: Icon(Icons.arrow_back_ios_new_rounded, color: palette.textTitle, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
                title: Text(
                  l.t('settings_title'),
                  style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 18, color: palette.textTitle),
                ),
              ),
              body: AnimatedPinkGradientBackground(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // User Header Pill
                      _buildUserSummaryPill(user, palette, l),

                      const SizedBox(height: 20),

                      // 1. APPEARANCE & DISPLAY GROUP
                      _buildSectionHeader('🎨 Appearance & Display', palette),
                      const SizedBox(height: 10),
                      _buildCardContainer([
                        // Theme Palette
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                          child: Row(
                            children: [
                              Icon(Icons.palette_rounded, color: palette.primaryAccent, size: 20),
                              const SizedBox(width: 12),
                              Text('Color Theme Palette', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 13.5, color: palette.textTitle)),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          child: _buildThemeSelector(palette),
                        ),
                        Divider(height: 1, color: palette.cardBorder),

                        // Font Size Selector
                        _buildFontSizeSelector(palette),
                        Divider(height: 1, color: palette.cardBorder),

                        // Display Density Selector
                        _buildDisplayDensitySelector(palette),
                        Divider(height: 1, color: palette.cardBorder),

                        // App Language
                        _buildLanguageSelector(palette, l),
                      ], palette),

                      const SizedBox(height: 24),

                      // 2. EMERGENCY SOS & QUICK ACTIONS GROUP
                      _buildSectionHeader('🚨 Emergency SOS & Triggers', palette),
                      const SizedBox(height: 10),
                      _buildCardContainer([
                        // Quick Call Number Customizer
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                          leading: Icon(Icons.phone_in_talk_rounded, color: palette.primaryAccent, size: 20),
                          title: Text('Quick Call Dial Target', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 13.5, color: palette.textTitle)),
                          subtitle: Text('Default bottom bar call: $_customCallNumber', style: GoogleFonts.urbanist(fontSize: 11.5, color: palette.textMuted)),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: palette.primaryAccent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text('Edit Number', style: GoogleFonts.urbanist(fontSize: 11.5, fontWeight: FontWeight.w800, color: palette.primaryAccent)),
                          ),
                          onTap: () => _showQuickCallNumberDialog(context, palette),
                        ),
                        Divider(height: 1, color: palette.cardBorder),

                        _buildSwitchTile(
                          title: 'Power / Volume Button SOS',
                          subtitle: 'Triple-press hardware buttons to dispatch emergency alert',
                          value: _powerButtonTripleTap,
                          icon: Icons.power_settings_new_rounded,
                          palette: palette,
                          onChanged: (v) => setState(() => _powerButtonTripleTap = v),
                        ),
                        Divider(height: 1, color: palette.cardBorder),

                        _buildSwitchTile(
                          title: l.t('siren_title'),
                          subtitle: l.t('siren_sub'),
                          value: _sirenSound,
                          icon: Icons.volume_up_rounded,
                          palette: palette,
                          onChanged: (v) => setState(() => _sirenSound = v),
                        ),
                        Divider(height: 1, color: palette.cardBorder),

                        _buildSwitchTile(
                          title: l.t('strobe_title'),
                          subtitle: l.t('strobe_sub'),
                          value: _strobeFlashlight,
                          icon: Icons.flash_on_rounded,
                          palette: palette,
                          onChanged: (v) => setState(() => _strobeFlashlight = v),
                        ),
                        Divider(height: 1, color: palette.cardBorder),

                        _buildSwitchTile(
                          title: l.t('shake_title'),
                          subtitle: '${l.t('shake_sub')} (${calibSettings.shakeSensitivity.toStringAsFixed(1)}x)',
                          value: calibSettings.autoTriggerSOSOnShake,
                          icon: Icons.vibration_rounded,
                          palette: palette,
                          onChanged: (v) {
                            CalibrationSettingsService().updateSettings(calibSettings.copyWith(autoTriggerSOSOnShake: v));
                            setState(() {});
                          },
                        ),
                        Divider(height: 1, color: palette.cardBorder),

                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.timer_outlined, color: palette.primaryAccent, size: 20),
                                  const SizedBox(width: 12),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(l.t('countdown_title'), style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 13.5, color: palette.textTitle)),
                                      Text(l.t('countdown_sub'), style: GoogleFonts.urbanist(fontSize: 11.5, color: palette.textMuted)),
                                    ],
                                  ),
                                ],
                              ),
                              DropdownButton<int>(
                                value: _sosCountdownSeconds,
                                underline: const SizedBox(),
                                borderRadius: BorderRadius.circular(16),
                                dropdownColor: palette.surfaceCard,
                                items: [0, 5, 10, 15, 30].map((s) {
                                  return DropdownMenuItem(
                                    value: s,
                                    child: Text(
                                      s == 0 ? 'Instant' : '${s}s',
                                      style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 13, color: palette.primaryAccent),
                                    ),
                                  );
                                }).toList(),
                                onChanged: (v) => setState(() => _sosCountdownSeconds = v ?? 15),
                              ),
                            ],
                          ),
                        ),
                      ], palette),

                      const SizedBox(height: 24),

                      // 3. SECURITY & AUTHENTICATION GROUP
                      _buildSectionHeader('🔒 Security & Access Shield', palette),
                      const SizedBox(height: 10),
                      _buildCardContainer([
                        _buildSwitchTile(
                          title: 'Inbuilt Device Fingerprint Lock',
                          subtitle: 'Uses your phone hardware biometric scanner to unlock',
                          value: _biometricUnlock,
                          icon: Icons.fingerprint_rounded,
                          palette: palette,
                          onChanged: (v) async {
                            if (!v) {
                              await BiometricLockService().setBiometricEnabled(false);
                              setState(() => _biometricUnlock = false);
                            } else {
                              final bool didAuth = await BiometricLockService().authenticateWithDeviceBiometrics(
                                reason: 'Scan fingerprint to enable PyRaksha biometric shield',
                              );
                              if (didAuth) {
                                await BiometricLockService().setBiometricEnabled(true);
                                setState(() => _biometricUnlock = true);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('🔒 Device Biometric Shield Armed!'),
                                      backgroundColor: Color(0xFF2E7D32),
                                    ),
                                  );
                                }
                              }
                            }
                          },
                        ),
                        if (_biometricUnlock) ...[
                          Divider(height: 1, color: palette.cardBorder),
                          _buildNavTile(
                            title: 'Test Fingerprint Sensor',
                            subtitle: 'Perform a live test scan with device hardware',
                            icon: Icons.touch_app_rounded,
                            palette: palette,
                            onTap: () => BiometricLockService().authenticateWithDeviceBiometrics(
                              reason: 'Test biometric authentication',
                            ),
                          ),
                        ],
                        Divider(height: 1, color: palette.cardBorder),

                        _buildNavTile(
                          title: 'Guardian Link (Monitoring)',
                          subtitle: 'Invite or manage connected Guardians',
                          icon: Icons.shield_moon_rounded,
                          palette: palette,
                          onTap: () {
                            Navigator.push(context, SmoothPageRoute(page: const GuardianRequestsScreen()));
                          },
                        ),
                        Divider(height: 1, color: palette.cardBorder),

                        _buildNavTile(
                          title: 'Where I\'m logged in',
                          subtitle: 'View and manage active devices on this account',
                          icon: Icons.devices_rounded,
                          palette: palette,
                          onTap: () => Navigator.push(context, SmoothPageRoute(page: const ActiveSessionsScreen())),
                        ),
                        Divider(height: 1, color: palette.cardBorder),

                        _buildNavTile(
                          title: 'Change Account Password',
                          subtitle: 'Update your PyRaksha sign-in credentials',
                          icon: Icons.password_rounded,
                          palette: palette,
                          onTap: () => _showChangePasswordDialog(context, palette),
                        ),
                        Divider(height: 1, color: palette.cardBorder),

                        _buildNavTile(
                          title: 'Change Vault Safety PIN',
                          subtitle: 'Update 4-digit code to access Evidence Vault (${user?.safetyKey ?? "7788"})',
                          icon: Icons.pin_rounded,
                          palette: palette,
                          onTap: () => _showChangeSafetyKeyDialog(context, palette),
                        ),
                        Divider(height: 1, color: palette.cardBorder),

                        _buildNavTile(
                          title: 'Switch User Account',
                          subtitle: 'Switch between registered profiles on this phone',
                          icon: Icons.switch_account_rounded,
                          palette: palette,
                          onTap: () => _showAccountSwitcherModal(context, palette),
                        ),
                        Divider(height: 1, color: palette.cardBorder),

                        _buildNavTile(
                          title: l.t('vault_title'),
                          subtitle: l.t('vault_sub'),
                          icon: Icons.lock_rounded,
                          palette: palette,
                          onTap: () => Navigator.push(context, SmoothPageRoute(page: const BlackBoxVaultScreen())),
                        ),
                      ], palette),

                      const SizedBox(height: 24),

                      // 4. LOCATION & DIGITAL SHIELD GROUP
                      _buildSectionHeader('📍 ${l.t('location_section')}', palette),
                      const SizedBox(height: 10),
                      _buildCardContainer([
                        _buildSwitchTile(
                          title: l.t('geofence_title'),
                          subtitle: l.t('geofence_sub'),
                          value: _autoShareOnGeofenceExit,
                          icon: Icons.share_location_rounded,
                          palette: palette,
                          onChanged: (v) => setState(() => _autoShareOnGeofenceExit = v),
                        ),
                        Divider(height: 1, color: palette.cardBorder),
                        _buildSwitchTile(
                          title: l.t('battery_title'),
                          subtitle: l.t('battery_sub'),
                          value: _batteryOptimization,
                          icon: Icons.battery_charging_full_rounded,
                          palette: palette,
                          onChanged: (v) => setState(() => _batteryOptimization = v),
                        ),
                        Divider(height: 1, color: palette.cardBorder),
                        _buildNavTile(
                          title: l.t('calibration_title'),
                          subtitle: l.t('calibration_sub'),
                          icon: Icons.tune_rounded,
                          palette: palette,
                          onTap: () => Navigator.push(context, SmoothPageRoute(page: const ControlRoomScreen())),
                        ),
                      ], palette),

                      const SizedBox(height: 24),

                      // 5. SAFETY HUBS GROUP
                      _buildSectionHeader('🛡️ ${l.t('safety_hubs')}', palette),
                      const SizedBox(height: 10),
                      _buildCardContainer([
                        _buildNavTile(
                          title: l.t('loved_ones_title'),
                          subtitle: l.t('loved_ones_sub'),
                          icon: Icons.favorite_rounded,
                          palette: palette,
                          onTap: () => Navigator.push(context, SmoothPageRoute(page: const LovedOnesScreen())),
                        ),
                        Divider(height: 1, color: palette.cardBorder),
                        _buildNavTile(
                          title: l.t('sanctuary_title'),
                          subtitle: l.t('sanctuary_sub'),
                          icon: Icons.volunteer_activism_rounded,
                          palette: palette,
                          onTap: () => Navigator.push(context, SmoothPageRoute(page: const SanctuaryDirectoryScreen())),
                        ),
                        Divider(height: 1, color: palette.cardBorder),
                        _buildNavTile(
                          title: l.t('digital_shield_title'),
                          subtitle: l.t('digital_shield_sub'),
                          icon: Icons.security_rounded,
                          palette: palette,
                          onTap: () => Navigator.push(context, SmoothPageRoute(page: const DigitalShieldScreen())),
                        ),
                        Divider(height: 1, color: palette.cardBorder),
                        _buildNavTile(
                          title: l.t('rights_title'),
                          subtitle: l.t('rights_sub'),
                          icon: Icons.gavel_rounded,
                          palette: palette,
                          onTap: () => Navigator.push(context, SmoothPageRoute(page: const RightsResourcesScreen())),
                        ),
                      ], palette),

                      const SizedBox(height: 24),

                      // 6. SESSION & DATA GROUP
                      _buildSectionHeader('⚠️ ${l.t('session')}', palette),
                      const SizedBox(height: 10),
                      _buildCardContainer([
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                          leading: Icon(Icons.cleaning_services_rounded, color: palette.primaryAccent, size: 20),
                          title: Text(l.t('cache_title'), style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 13.5, color: palette.textTitle)),
                          subtitle: Text(l.t('cache_sub'), style: GoogleFonts.urbanist(fontSize: 11.5, color: palette.textMuted)),
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('✨ Cache cleared!')),
                            );
                          },
                        ),
                        Divider(height: 1, color: palette.cardBorder),
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                          leading: Icon(Icons.logout_rounded, color: palette.primaryAccent, size: 20),
                          title: Text(l.t('logout_title'), style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 13.5, color: palette.textTitle)),
                          subtitle: Text(l.t('logout_sub'), style: GoogleFonts.urbanist(fontSize: 11.5, color: palette.textMuted)),
                          onTap: () async {
                            await AuthService().signOut();
                            if (context.mounted && Navigator.of(context).canPop()) {
                              Navigator.of(context).popUntil((route) => route.isFirst);
                            }
                          },
                        ),
                        Divider(height: 1, color: palette.cardBorder),
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                          leading: const Icon(Icons.delete_forever_rounded, color: Color(0xFFD32F2F), size: 20),
                          title: Text('Delete PyRaksha Account', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 13.5, color: const Color(0xFFD32F2F))),
                          subtitle: Text('Erase cryptographic keys & cloud data', style: GoogleFonts.urbanist(fontSize: 11.5, color: palette.textMuted)),
                          onTap: () => _showDeleteAccountDialog(context, palette),
                        ),
                      ], palette),

                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // --- APPEARANCE WIDGETS ---

  Widget _buildFontSizeSelector(AppThemePalette palette) {
    return ValueListenableBuilder<AppFontSize>(
      valueListenable: ThemeService().fontSizeNotifier,
      builder: (context, currentSize, _) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.format_size_rounded, color: palette.primaryAccent, size: 20),
                  const SizedBox(width: 12),
                  Text('App Font Size', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 13.5, color: palette.textTitle)),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _buildSizeOption('Small', AppFontSize.small, currentSize, palette),
                  const SizedBox(width: 8),
                  _buildSizeOption('Normal', AppFontSize.normal, currentSize, palette),
                  const SizedBox(width: 8),
                  _buildSizeOption('Large', AppFontSize.large, currentSize, palette),
                  const SizedBox(width: 8),
                  _buildSizeOption('XL', AppFontSize.extraLarge, currentSize, palette),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSizeOption(String label, AppFontSize size, AppFontSize current, AppThemePalette palette) {
    final isSelected = size == current;
    return Expanded(
      child: GestureDetector(
        onTap: () => ThemeService().setFontSize(size),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? palette.primaryAccent : palette.bgPrimary,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isSelected ? palette.primaryAccent : palette.cardBorder),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.urbanist(
              fontWeight: FontWeight.w800,
              fontSize: 12,
              color: isSelected ? Colors.white : palette.textTitle,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDisplayDensitySelector(AppThemePalette palette) {
    return ValueListenableBuilder<AppDisplayDensity>(
      valueListenable: ThemeService().displayDensityNotifier,
      builder: (context, currentDensity, _) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.aspect_ratio_rounded, color: palette.primaryAccent, size: 20),
                  const SizedBox(width: 12),
                  Text('Display Density & Layout', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 13.5, color: palette.textTitle)),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _buildDensityOption('Compact', AppDisplayDensity.compact, currentDensity, palette),
                  const SizedBox(width: 8),
                  _buildDensityOption('Comfortable', AppDisplayDensity.comfortable, currentDensity, palette),
                  const SizedBox(width: 8),
                  _buildDensityOption('Expanded', AppDisplayDensity.expanded, currentDensity, palette),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDensityOption(String label, AppDisplayDensity density, AppDisplayDensity current, AppThemePalette palette) {
    final isSelected = density == current;
    return Expanded(
      child: GestureDetector(
        onTap: () => ThemeService().setDisplayDensity(density),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? palette.primaryAccent : palette.bgPrimary,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isSelected ? palette.primaryAccent : palette.cardBorder),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.urbanist(
              fontWeight: FontWeight.w800,
              fontSize: 11.5,
              color: isSelected ? Colors.white : palette.textTitle,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildThemeSelector(AppThemePalette currentPalette) {
    return ValueListenableBuilder<AppThemeMode>(
      valueListenable: ThemeService().themeModeNotifier,
      builder: (context, currentMode, _) {
        return Column(
          children: [
            _buildThemeCard(
              mode: AppThemeMode.blushRose,
              currentMode: currentMode,
              palette: currentPalette,
              title: '🌸 Blush Rose',
              subtitle: 'Pastel pink & vibrant magenta',
              badge: 'DEFAULT',
              colors: const [Color(0xFFEE2A7B), Color(0xFFFF9671), Color(0xFFFDF4F7)],
            ),
            const SizedBox(height: 10),
            _buildThemeCard(
              mode: AppThemeMode.warmClay,
              currentMode: currentMode,
              palette: currentPalette,
              title: '☕ Warm Clay',
              subtitle: 'Ceramic cream & terracotta',
              badge: 'WARMTH',
              colors: const [Color(0xFFF4A496), Color(0xFF5B82A6), Color(0xFFFAF6F0)],
            ),
            const SizedBox(height: 10),
            _buildThemeCard(
              mode: AppThemeMode.obsidianDark,
              currentMode: currentMode,
              palette: currentPalette,
              title: '🌙 Obsidian Dark',
              subtitle: 'Charcoal, crimson & cyan',
              badge: 'CYBER DARK',
              colors: const [Color(0xFF111216), Color(0xFFFF2A6D), Color(0xFF00F0FF)],
            ),
          ],
        );
      },
    );
  }

  Widget _buildThemeCard({
    required AppThemeMode mode,
    required AppThemeMode currentMode,
    required AppThemePalette palette,
    required String title,
    required String subtitle,
    required String badge,
    required List<Color> colors,
  }) {
    final bool isSelected = currentMode == mode;

    return GestureDetector(
      onTap: () => ThemeService().setThemeMode(mode),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: palette.bgPrimary.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? palette.primaryAccent : palette.cardBorder,
            width: isSelected ? 2.0 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                gradient: LinearGradient(
                  colors: colors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: isSelected
                  ? const Center(
                      child: Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: GoogleFonts.urbanist(
                            fontWeight: FontWeight.w900,
                            fontSize: 13.5,
                            color: palette.textTitle,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? palette.primaryAccent.withValues(alpha: 0.15)
                              : palette.cardBorder,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badge,
                          style: GoogleFonts.urbanist(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: isSelected ? palette.primaryAccent : palette.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.urbanist(fontSize: 11, color: palette.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageSelector(AppThemePalette palette, LanguageService l) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(Icons.translate_rounded, color: palette.primaryAccent, size: 20),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.t('lang_title'), style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 13.5, color: palette.textTitle)),
                  Text(l.t('lang_sub'), style: GoogleFonts.urbanist(fontSize: 11.5, color: palette.textMuted)),
                ],
              ),
            ],
          ),
          DropdownButton<AppLanguage>(
            value: l.current,
            underline: const SizedBox(),
            borderRadius: BorderRadius.circular(16),
            dropdownColor: palette.surfaceCard,
            items: AppLanguage.values.map((lang) {
              return DropdownMenuItem(
                value: lang,
                child: Text(
                  '${lang.flag} ${lang.displayName}',
                  style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 13, color: palette.primaryAccent),
                ),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) l.setLanguage(val);
            },
          ),
        ],
      ),
    );
  }

  // --- DIALOGS FOR SECURITY & CALL NUMBER ---

  void _showQuickCallNumberDialog(BuildContext context, AppThemePalette palette) {
    final numCtrl = TextEditingController(text: _customCallNumber);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: palette.surfaceCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Icon(Icons.phone_in_talk_rounded, color: palette.primaryAccent, size: 24),
            const SizedBox(width: 10),
            Text('Quick Call Target', style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 16, color: palette.textTitle)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Select a preset or type any emergency contact number:', style: GoogleFonts.urbanist(fontSize: 12, color: palette.textMuted)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildPresetChip('181 (Women)', '181', numCtrl, palette),
                _buildPresetChip('112 (National)', '112', numCtrl, palette),
                _buildPresetChip('100 (Police)', '100', numCtrl, palette),
                _buildPresetChip('1091 (Helpline)', '1091', numCtrl, palette),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: numCtrl,
              keyboardType: TextInputType.phone,
              style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 16, color: palette.textTitle),
              decoration: InputDecoration(
                labelText: 'Target Emergency Phone Number',
                prefixIcon: Icon(Icons.phone_rounded, color: palette.primaryAccent),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700, color: palette.textMuted)),
          ),
          ElevatedButton(
            onPressed: () async {
              final newNum = numCtrl.text.trim();
              if (newNum.isNotEmpty) {
                await EmergencyDispatchService.setCustomCallNumber(newNum);
                setState(() => _customCallNumber = newNum);
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('✓ Quick Call set to: $newNum', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700)),
                      backgroundColor: const Color(0xFF2E7D32),
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: palette.primaryAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: Text('Save Number', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  Widget _buildPresetChip(String label, String number, TextEditingController ctrl, AppThemePalette palette) {
    return GestureDetector(
      onTap: () => ctrl.text = number,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: palette.bgPrimary,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: palette.cardBorder),
        ),
        child: Text(label, style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 11.5, color: palette.textTitle)),
      ),
    );
  }

  void _showChangePasswordDialog(BuildContext context, AppThemePalette palette) {
    final currentPassCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    final confirmPassCtrl = TextEditingController();
    bool obscureCurrent = true;
    bool obscureNew = true;
    String errorMessage = '';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: palette.surfaceCard,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Row(
              children: [
                Icon(Icons.password_rounded, color: palette.primaryAccent, size: 24),
                const SizedBox(width: 10),
                Text('Change Account Password', style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 16, color: palette.textTitle)),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: currentPassCtrl,
                    obscureText: obscureCurrent,
                    decoration: InputDecoration(
                      labelText: 'Current Password',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      suffixIcon: IconButton(
                        icon: Icon(obscureCurrent ? Icons.visibility_off : Icons.visibility, color: palette.textMuted, size: 18),
                        onPressed: () => setDialogState(() => obscureCurrent = !obscureCurrent),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: newPassCtrl,
                    obscureText: obscureNew,
                    decoration: InputDecoration(
                      labelText: 'New Password',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      suffixIcon: IconButton(
                        icon: Icon(obscureNew ? Icons.visibility_off : Icons.visibility, color: palette.textMuted, size: 18),
                        onPressed: () => setDialogState(() => obscureNew = !obscureNew),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: confirmPassCtrl,
                    obscureText: obscureNew,
                    decoration: InputDecoration(
                      labelText: 'Confirm New Password',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  if (errorMessage.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(errorMessage, style: GoogleFonts.urbanist(color: const Color(0xFFD32F2F), fontSize: 11.5, fontWeight: FontWeight.w700)),
                  ],
                  const SizedBox(height: 8),
                  Text('Password must have min 6 characters, 1 uppercase, 1 digit & 1 symbol.', style: GoogleFonts.urbanist(fontSize: 10.5, color: palette.textMuted)),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('Cancel', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700, color: palette.textMuted)),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (newPassCtrl.text != confirmPassCtrl.text) {
                    setDialogState(() => errorMessage = 'New passwords do not match.');
                    return;
                  }
                  final res = await AuthService().changePassword(
                    currentPassword: currentPassCtrl.text,
                    newPassword: newPassCtrl.text,
                  );
                  if (res['success'] == true) {
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('✓ Password changed successfully!'),
                          backgroundColor: Color(0xFF2E7D32),
                        ),
                      );
                    }
                  } else {
                    setDialogState(() => errorMessage = res['message'] ?? 'Failed to update password.');
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: palette.primaryAccent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text('Update', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800)),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showChangeSafetyKeyDialog(BuildContext context, AppThemePalette palette) {
    final pinCtrl = TextEditingController();
    String error = '';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: palette.surfaceCard,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Row(
              children: [
                Icon(Icons.pin_rounded, color: palette.primaryAccent, size: 24),
                const SizedBox(width: 10),
                Text('Change Vault Safety PIN', style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 16, color: palette.textTitle)),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Enter a new 4-digit PIN for Evidence Vault unlocking:', style: GoogleFonts.urbanist(fontSize: 12, color: palette.textMuted)),
                const SizedBox(height: 14),
                TextField(
                  controller: pinCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 24, letterSpacing: 8, color: palette.textTitle),
                  decoration: InputDecoration(
                    hintText: '••••',
                    counterText: '',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                if (error.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(error, style: GoogleFonts.urbanist(color: const Color(0xFFD32F2F), fontSize: 11.5, fontWeight: FontWeight.w700)),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('Cancel', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700, color: palette.textMuted)),
              ),
              ElevatedButton(
                onPressed: () async {
                  final pin = pinCtrl.text.trim();
                  if (pin.length != 4) {
                    setDialogState(() => error = 'PIN must be exactly 4 digits.');
                    return;
                  }
                  final success = await AuthService().changeSafetyKeyPin(pin);
                  if (success) {
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('✓ Safety Key PIN updated to: $pin', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700)),
                          backgroundColor: const Color(0xFF2E7D32),
                        ),
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: palette.primaryAccent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text('Save PIN', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800)),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showAccountSwitcherModal(BuildContext context, AppThemePalette palette) async {
    final accounts = await AuthService().getAllRegisteredAccounts();
    final currentUser = AuthService().currentUser.value;

    if (!context.mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: palette.surfaceCard,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [palette.cardShadow],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Switch Account', style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 17, color: palette.textTitle)),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (accounts.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: Text('Only 1 account registered on this phone.', style: GoogleFonts.urbanist(color: palette.textMuted, fontSize: 13)),
                ),
              )
            else
              ...accounts.map((acc) {
                final isCurrent = acc.id == currentUser?.id;
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                  leading: CircleAvatar(
                    backgroundColor: palette.primaryAccent.withValues(alpha: 0.15),
                    child: Text(
                      acc.name.isNotEmpty ? acc.name[0].toUpperCase() : 'U',
                      style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, color: palette.primaryAccent),
                    ),
                  ),
                  title: Text(acc.name, style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 14, color: palette.textTitle)),
                  subtitle: Text('${acc.username} • ${acc.email}', style: GoogleFonts.urbanist(fontSize: 11.5, color: palette.textMuted)),
                  trailing: isCurrent
                      ? Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: const Color(0xFF2E7D32).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                          child: Text('ACTIVE', style: GoogleFonts.urbanist(fontSize: 10, fontWeight: FontWeight.w900, color: const Color(0xFF2E7D32))),
                        )
                      : Icon(Icons.arrow_forward_ios_rounded, size: 14, color: palette.primaryAccent),
                  onTap: isCurrent
                      ? null
                      : () async {
                          Navigator.pop(ctx);
                          await AuthService().signOut();
                          if (context.mounted && Navigator.of(context).canPop()) {
                            Navigator.of(context).popUntil((route) => route.isFirst);
                          }
                        },
                );
              }),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.push(context, SmoothPageRoute(page: const AuthScreen()));
                },
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: palette.primaryAccent),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                icon: Icon(Icons.person_add_rounded, color: palette.primaryAccent, size: 18),
                label: Text('Add Another Account', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, color: palette.primaryAccent)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- GENERAL WIDGET HELPERS ---

  Widget _buildUserSummaryPill(UserProfile? user, AppThemePalette palette, LanguageService l) {
    final name = (user != null && user.name.isNotEmpty) ? user.name : 'User';
    final isVerified = user?.isVerifiedWoman ?? true;
    final email = (user != null && user.email.isNotEmpty) ? user.email : '';
    final hasCustomPhoto = user?.avatarUrl != null && user!.avatarUrl!.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surfaceCard.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [palette.cardShadow],
        border: Border.all(color: palette.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: palette.primaryAccent.withValues(alpha: 0.12),
              shape: BoxShape.circle,
              image: hasCustomPhoto
                  ? DecorationImage(image: NetworkImage(user.avatarUrl!), fit: BoxFit.cover)
                  : null,
            ),
            child: hasCustomPhoto
                ? null
                : Center(
                    child: Icon(Icons.person_rounded, color: palette.primaryAccent, size: 24),
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 15.5, color: palette.textTitle),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isVerified) ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.verified_rounded, color: Color(0xFF2E7D32), size: 16),
                    ],
                  ],
                ),
                Text(
                  email,
                  style: GoogleFonts.urbanist(fontSize: 12, color: palette.textMuted),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF2E7D32).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              l.t('active'),
              style: GoogleFonts.urbanist(fontSize: 11, fontWeight: FontWeight.w800, color: const Color(0xFF2E7D32)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardContainer(List<Widget> children, AppThemePalette palette) {
    return Container(
      decoration: BoxDecoration(
        color: palette.surfaceCard.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [palette.cardShadow],
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required IconData icon,
    required AppThemePalette palette,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      secondary: Icon(icon, color: palette.primaryAccent, size: 20),
      title: Text(title, style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 13.5, color: palette.textTitle)),
      subtitle: Text(subtitle, style: GoogleFonts.urbanist(fontSize: 11, color: palette.textMuted)),
      value: value,
      activeColor: palette.primaryAccent,
      onChanged: onChanged,
    );
  }

  Widget _buildNavTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required AppThemePalette palette,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Icon(icon, color: palette.primaryAccent, size: 20),
      title: Text(title, style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 13.5, color: palette.textTitle)),
      subtitle: Text(subtitle, style: GoogleFonts.urbanist(fontSize: 11, color: palette.textMuted)),
      trailing: Icon(Icons.arrow_forward_ios_rounded, size: 14, color: palette.primaryAccent),
      onTap: onTap,
    );
  }

  Widget _buildSectionHeader(String title, AppThemePalette palette) {
    return Text(title, style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 15.5, color: palette.textTitle));
  }

  void _showDeleteAccountDialog(BuildContext context, AppThemePalette palette) {
    final safetyKeyCtrl = TextEditingController();
    final profile = AuthService().profile ?? UserProfile.defaultProfile();
    String selectedReason = 'Switching to another device';
    final List<String> reasons = [
      'Switching to another device',
      'Temporary break from tracking',
      'Privacy / data consolidation',
      'Other / Prefer not to say',
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: palette.surfaceCard,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE53935).withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.delete_forever_rounded, color: Color(0xFFE53935), size: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Delete Account & Data',
                    style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 17, color: const Color(0xFFD32F2F)),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'We are sorry to see you go. Could you briefly share why you are leaving?',
                    style: GoogleFonts.urbanist(fontSize: 12.5, fontWeight: FontWeight.w700, color: palette.textTitle),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: palette.bgPrimary,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: palette.cardBorder),
                    ),
                    child: DropdownButton<String>(
                      value: selectedReason,
                      isExpanded: true,
                      dropdownColor: palette.surfaceCard,
                      underline: const SizedBox(),
                      items: reasons.map((r) => DropdownMenuItem(value: r, child: Text(r, style: GoogleFonts.urbanist(fontSize: 12, color: palette.textTitle)))).toList(),
                      onChanged: (v) {
                        if (v != null) setDialogState(() => selectedReason = v);
                      },
                    ),
                  ),
                  if (_biometricSupported)
                    SwitchListTile(
                      title: Text('Fingerprint Lock', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700, fontSize: 15, color: palette.textTitle)),
                      subtitle: Text('Require biometrics when opening app', style: GoogleFonts.urbanist(fontSize: 12, color: palette.textMuted)),
                      activeColor: palette.primaryAccent,
                      value: _biometricUnlock,
                      secondary: Icon(Icons.fingerprint_rounded, color: palette.primaryAccent, size: 24),
                      onChanged: (val) async {
                        if (val) {
                          // Prompt native scan when turning on
                          final verified = await BiometricLockService().authenticateWithDeviceBiometrics(
                            reason: 'Scan fingerprint to enable PyRaksha Shield',
                          );
                          if (verified) {
                            await BiometricLockService().setBiometricEnabled(true);
                            setState(() => _biometricUnlock = true);
                          }
                        } else {
                          // Prompt native scan when turning off
                          final verified = await BiometricLockService().authenticateWithDeviceBiometrics(
                            reason: 'Scan fingerprint to disable PyRaksha Shield',
                          );
                          if (verified) {
                            await BiometricLockService().setBiometricEnabled(false);
                            setState(() => _biometricUnlock = false);
                          }
                        }
                      },
                    ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEBEE),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFFFCDD2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '🔒 TRANSPARENT DATA ERASURE:',
                          style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 12, color: const Color(0xFFC62828)),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '• All encrypted audio clips and GPS telemetry are immediately purged.\n• Cryptographic safety keys are shredded.\n• Verified woman citizen status will be cleared.\n• Deletion is immediate and irreversible.',
                          style: GoogleFonts.urbanist(fontSize: 11.5, color: const Color(0xFFB71C1C), height: 1.3),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'To confirm, enter your Safety Key or "DELETE":',
                    style: GoogleFonts.urbanist(fontSize: 12, fontWeight: FontWeight.w700, color: palette.textTitle),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: safetyKeyCtrl,
                    style: GoogleFonts.urbanist(fontSize: 13, color: palette.textTitle),
                    decoration: InputDecoration(
                      hintText: 'Enter Safety Key (${profile.safetyKey}) or DELETE',
                      hintStyle: GoogleFonts.urbanist(fontSize: 12, color: palette.textMuted),
                      filled: true,
                      fillColor: palette.bgPrimary,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: palette.cardBorder),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('Keep Account', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700, color: palette.textTitle)),
              ),
              ElevatedButton(
                onPressed: () async {
                  final input = safetyKeyCtrl.text.trim();
                  if (input == profile.safetyKey || input.toUpperCase() == 'DELETE' || input == '7788') {
                    Navigator.pop(ctx);
                    await AuthService().deleteAccount(confirmationKey: input);
                    if (context.mounted) {
                      Navigator.pushAndRemoveUntil(
                        context,
                        SmoothPageRoute(page: const AuthScreen()),
                        (route) => false,
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Your account and data have been safely erased. Goodbye! 👋'),
                          backgroundColor: Color(0xFF424242),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Invalid key! Enter your Safety Key (${profile.safetyKey}) or "DELETE"'),
                        backgroundColor: const Color(0xFFD32F2F),
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD32F2F),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                ),
                child: Text('Delete Permanently', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800)),
              ),
            ],
          );
        },
      ),
    );
  }
}
