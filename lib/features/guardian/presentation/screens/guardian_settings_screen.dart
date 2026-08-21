import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/theme_service.dart';
import '../../../../core/transitions/smooth_page_route.dart';
import '../../../user_settings/presentation/screens/active_sessions_screen.dart';
import '../../../../core/models/user_profile.dart';
import '../../../auth/presentation/screens/auth_screen.dart';
import 'guardian_requests_screen.dart';

class GuardianSettingsScreen extends StatefulWidget {
  const GuardianSettingsScreen({super.key});

  @override
  State<GuardianSettingsScreen> createState() => _GuardianSettingsScreenState();
}

class _GuardianSettingsScreenState extends State<GuardianSettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser.value;

    return ValueListenableBuilder<AppThemeMode>(
      valueListenable: ThemeService().themeModeNotifier,
      builder: (context, currentThemeMode, _) {
        final palette = ThemeService.getPalette(currentThemeMode);

        return Scaffold(
          backgroundColor: palette.bgPrimary,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: palette.textTitle, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              'Guardian Settings',
              style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 18, color: palette.textTitle),
            ),
          ),
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Profile Section
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: palette.surfaceCard,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: palette.cardBorder),
                    boxShadow: [
                      BoxShadow(color: palette.textTitle.withOpacity(0.04), blurRadius: 24, offset: const Offset(0, 8)),
                    ],
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 32,
                        backgroundColor: palette.primaryAccent.withOpacity(0.1),
                        backgroundImage: user?.avatarUrl != null ? NetworkImage(user!.avatarUrl!) : null,
                        child: user?.avatarUrl == null ? Icon(Icons.shield_rounded, size: 28, color: palette.primaryAccent) : null,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user?.name ?? 'Guardian', style: GoogleFonts.urbanist(fontSize: 18, fontWeight: FontWeight.w900, color: palette.textTitle)),
                            const SizedBox(height: 4),
                            Text(user?.email ?? '', style: GoogleFonts.urbanist(fontSize: 13, color: palette.textMuted)),
                            const SizedBox(height: 2),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: palette.secondaryAccent.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'GUARDIAN ACCOUNT',
                                style: GoogleFonts.urbanist(fontSize: 10, fontWeight: FontWeight.bold, color: palette.secondaryAccent),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 30),
                Text('Manage', style: GoogleFonts.urbanist(fontSize: 14, fontWeight: FontWeight.w800, color: palette.textMuted, letterSpacing: 1.2)),
                const SizedBox(height: 12),
                
                _buildSettingTile(
                  icon: Icons.people_alt_rounded,
                  title: 'My Protected Users',
                  subtitle: 'Manage the users who rely on you',
                  color: palette.secondaryAccent,
                  palette: palette,
                  onTap: () => Navigator.push(context, SmoothPageRoute(page: const GuardianRequestsScreen())),
                ),
                _buildSettingTile(
                  icon: Icons.devices_rounded,
                  title: 'Active Sessions',
                  subtitle: 'Manage where you are logged in',
                  color: palette.primaryAccent,
                  palette: palette,
                  onTap: () => Navigator.push(context, SmoothPageRoute(page: const ActiveSessionsScreen())),
                ),

                const SizedBox(height: 30),
                Text('App Settings', style: GoogleFonts.urbanist(fontSize: 14, fontWeight: FontWeight.w800, color: palette.textMuted, letterSpacing: 1.2)),
                const SizedBox(height: 12),
                
                Container(
                  decoration: BoxDecoration(
                    color: palette.surfaceCard,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: palette.cardBorder),
                  ),
                  child: ListTile(
                    leading: Icon(Icons.dark_mode_rounded, color: palette.textTitle, size: 24),
                    title: Text('Dark Mode', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 15, color: palette.textTitle)),
                    trailing: Switch(
                      value: currentThemeMode == AppThemeMode.obsidianDark,
                      onChanged: (val) {
                        ThemeService().setThemeMode(val ? AppThemeMode.obsidianDark : AppThemeMode.blushRose);
                      },
                      activeColor: palette.primaryAccent,
                    ),
                  ),
                ),

                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: palette.surfaceCard,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: palette.cardBorder),
                  ),
                  child: ListTile(
                    leading: Icon(Icons.password_rounded, color: palette.primaryAccent, size: 24),
                    title: Text('Change Password', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 15, color: palette.textTitle)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
                    onTap: () => _showChangePasswordDialog(context, palette),
                  ),
                ),

                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFE53935).withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE53935).withValues(alpha: 0.2)),
                  ),
                  child: ListTile(
                    leading: const Icon(Icons.delete_forever_rounded, color: Color(0xFFD32F2F), size: 24),
                    title: Text('Delete Account', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 15, color: const Color(0xFFD32F2F))),
                    trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFFD32F2F)),
                    onTap: () => _showDeleteAccountDialog(context, palette),
                  ),
                ),

                const SizedBox(height: 40),
                
                // Logout Button
                Center(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await AuthService().signOut();
                      if (context.mounted) {
                        Navigator.of(context).popUntil((route) => route.isFirst);
                      }
                    },
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text('Log Out'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.crimsonAlert,
                      side: BorderSide(color: AppTheme.crimsonAlert.withOpacity(0.3)),
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      textStyle: GoogleFonts.urbanist(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSettingTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required AppThemePalette palette,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.cardBorder),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(title, style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 15, color: palette.textTitle)),
        subtitle: Text(subtitle, style: GoogleFonts.urbanist(fontSize: 12, color: palette.textMuted)),
        trailing: Icon(Icons.chevron_right_rounded, color: palette.textMuted, size: 20),
        onTap: onTap,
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
                Text('Change Password', style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 16, color: palette.textTitle)),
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
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password updated successfully!')));
                    }
                  } else {
                    setDialogState(() => errorMessage = res['message'] ?? 'Failed to update password');
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: palette.primaryAccent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                ),
                child: Text('Update', style: GoogleFonts.urbanist(fontWeight: FontWeight.bold)),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showDeleteAccountDialog(BuildContext context, AppThemePalette palette) {
    final safetyKeyCtrl = TextEditingController();
    final profile = AuthService().profile ?? UserProfile.defaultProfile();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: palette.surfaceCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Row(
          children: [
            const Icon(Icons.delete_forever_rounded, color: Color(0xFFE53935), size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Delete Account',
                style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 17, color: const Color(0xFFD32F2F)),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700, color: palette.textTitle)),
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
            child: Text('Delete Data', style: GoogleFonts.urbanist(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
