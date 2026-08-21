import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/theme_service.dart';
import '../services/language_service.dart';
import '../transitions/smooth_page_route.dart';
import '../../features/user_settings/presentation/screens/profile_screen.dart';
import '../../features/transit_vault/presentation/screens/black_box_vault_screen.dart';
import '../../features/emergency/presentation/screens/loved_ones_screen.dart';
import 'user_avatar_view.dart';
import 'pyraksha_logo.dart';
import 'animated_pink_gradient_background.dart';

class SafetyFeaturesBottomSheet extends StatelessWidget {
  final VoidCallback onOpenStealth;
  final VoidCallback onOpenHavens;

  const SafetyFeaturesBottomSheet({
    super.key,
    required this.onOpenStealth,
    required this.onOpenHavens,
  });

  static void show(
    BuildContext context, {
    required VoidCallback onOpenStealth,
    required VoidCallback onOpenHavens,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (ctx) => SafetyFeaturesBottomSheet(
        onOpenStealth: onOpenStealth,
        onOpenHavens: onOpenHavens,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return ValueListenableBuilder<AppThemeMode>(
      valueListenable: ThemeService().themeModeNotifier,
      builder: (context, themeMode, _) {
        final palette = ThemeService.getPalette(themeMode);

        return ValueListenableBuilder<AppLanguage>(
          valueListenable: LanguageService().languageNotifier,
          builder: (context, lang, _) {
            final l = LanguageService();

            return ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(
              constraints: BoxConstraints(
                maxHeight: size.height * 0.85,
              ),
              decoration: BoxDecoration(
                color: palette.bgPrimary,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                border: Border.all(color: palette.cardBorder, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: palette.primaryAccent.withValues(alpha: 0.25),
                    blurRadius: 35,
                    spreadRadius: 2,
                    offset: const Offset(0, -6),
                  ),
                ],
              ),
              child: AnimatedPinkGradientBackground(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 12),
                    // Drag handle pill
                    Center(
                      child: Container(
                        width: 46,
                        height: 5,
                        decoration: BoxDecoration(
                          color: palette.primaryAccent.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Header
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [palette.primaryAccent, palette.primaryAccent.withValues(alpha: 0.8)],
                              ),
                              boxShadow: [palette.cardShadow],
                            ),
                            child: const PyRakshaLogo(size: 22, color: Colors.white),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l.t('safety_hubs'),
                                  style: GoogleFonts.urbanist(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: palette.textTitle,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                Text(
                                  l.t('shield_sub'),
                                  style: GoogleFonts.urbanist(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: palette.primaryAccent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.close_rounded, color: palette.textTitle, size: 22),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Divider(color: palette.cardBorder, thickness: 1),
                    ),
                    const SizedBox(height: 8),

                    // Scrollable Bento Grid
                    Flexible(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                        child: Column(
                          children: [
                            // Featured Safety Tools
                            GridView.count(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 1.25,
                              children: [
                                _buildBentoCard(
                                  icon: Icons.mic_rounded,
                                  iconColor: palette.isDark ? const Color(0xFFFF2A6D) : const Color(0xFFE91E63),
                                  title: 'Audio Safety Vault',
                                  subtitle: 'Encrypted Evidence Logs',
                                  palette: palette,
                                  onTap: () {
                                    Navigator.pop(context);
                                    Navigator.push(context, SmoothPageRoute(page: const BlackBoxVaultScreen()));
                                  },
                                ),
                                _buildBentoCard(
                                  icon: Icons.share_location_rounded,
                                  iconColor: palette.isDark ? const Color(0xFF00F0FF) : const Color(0xFF9C27B0),
                                  title: 'Live Whereabouts',
                                  subtitle: (AuthService().profile?.isLocationSharingEnabled ?? false)
                                      ? 'Sharing with Guardians ✓'
                                      : 'Tap to share location',
                                  palette: palette,
                                  onTap: () {
                                    Navigator.pop(context);
                                    final current = AuthService().profile ?? UserProfile.defaultProfile();
                                    final newState = !current.isLocationSharingEnabled;
                                    AuthService().updateProfile(current.copyWith(isLocationSharingEnabled: newState));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          newState ? '✓ Live Whereabouts Sharing: ACTIVE — Guardians can see your location' : '✕ Live Whereabouts Sharing: PAUSED — Guardians cannot track you',
                                          style: GoogleFonts.urbanist(fontWeight: FontWeight.w700),
                                        ),
                                        backgroundColor: palette.primaryAccent,
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  },
                                ),
                                _buildBentoCard(
                                  icon: Icons.support_agent_rounded,
                                  iconColor: palette.isDark ? const Color(0xFFFF5252) : const Color(0xFFE53935),
                                  title: "Helpline 181 / 112",
                                  subtitle: '1-Tap Direct Dial',
                                  palette: palette,
                                  onTap: () async {
                                    Navigator.pop(context);
                                    final url = Uri.parse('tel:181');
                                    if (await canLaunchUrl(url)) await launchUrl(url);
                                  },
                                ),
                                _buildBentoCard(
                                  icon: Icons.favorite_rounded,
                                  iconColor: palette.isDark ? const Color(0xFF00E5FF) : const Color(0xFF00B4D8),
                                  title: "My Emergency Contacts",
                                  subtitle: 'Manage Safety Net & 15s Bypass',
                                  palette: palette,
                                  onTap: () {
                                    Navigator.pop(context);
                                    Navigator.push(context, SmoothPageRoute(page: const LovedOnesScreen()));
                                  },
                                ),
                              ],
                            ),

                            const SizedBox(height: 16),

                            // User Profile Bar
                            ValueListenableBuilder<UserProfile?>(
                              valueListenable: AuthService().currentUser,
                              builder: (context, profile, _) {
                                final user = profile ?? UserProfile.defaultProfile();
                                return InkWell(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    Navigator.pop(context);
                                    Navigator.push(
                                      context,
                                      SmoothPageRoute(page: const ProfileScreen()),
                                    );
                                  },
                                  borderRadius: BorderRadius.circular(20),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: palette.surfaceCard.withValues(alpha: 0.94),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: palette.cardBorder, width: 1.5),
                                      boxShadow: [palette.cardShadow],
                                    ),
                                    child: Row(
                                      children: [
                                        UserAvatarView(
                                          avatarUrl: user.avatarUrl,
                                          avatarIndex: user.avatarIndex,
                                          size: 38,
                                          borderColor: palette.primaryAccent,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Text(
                                                    user.name,
                                                    style: GoogleFonts.urbanist(
                                                      fontWeight: FontWeight.w900,
                                                      fontSize: 14,
                                                      color: palette.textTitle,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 4),
                                                  const Icon(Icons.verified_rounded, size: 13, color: Color(0xFF00E676)),
                                                ],
                                              ),
                                              Text(
                                                'Blood ${user.bloodGroup} • Safety Dossier',
                                                style: GoogleFonts.urbanist(
                                                  fontSize: 11,
                                                  color: palette.primaryAccent,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        OutlinedButton.icon(
                                          style: OutlinedButton.styleFrom(
                                            side: BorderSide(color: palette.primaryAccent.withValues(alpha: 0.45)),
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                          ),
                                          icon: Icon(Icons.person_outline_rounded, size: 14, color: palette.textTitle),
                                          label: Text(
                                            "Profile",
                                            style: GoogleFonts.urbanist(fontSize: 11.5, fontWeight: FontWeight.w800, color: palette.textTitle),
                                          ),
                                          onPressed: () {
                                            HapticFeedback.selectionClick();
                                            Navigator.pop(context);
                                            Navigator.push(
                                              context,
                                              SmoothPageRoute(page: const ProfileScreen()),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),

                            const SizedBox(height: 16),
                          ],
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
  },
);
  }

  Widget _buildBentoCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required AppThemePalette palette,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: palette.surfaceCard.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: palette.cardBorder, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: iconColor.withValues(alpha: palette.isDark ? 0.22 : 0.12),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.urbanist(
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    color: palette.textTitle,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.urbanist(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: palette.textMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
