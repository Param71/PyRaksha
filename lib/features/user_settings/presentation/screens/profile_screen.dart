import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/models/user_profile.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/theme_service.dart';
import '../../../../core/services/loved_ones_service.dart';
import '../../../../core/transitions/smooth_page_route.dart';
import '../../../../core/widgets/user_avatar_view.dart';
import '../../../../core/widgets/animated_pink_gradient_background.dart';
import '../../../../core/utils/device_image_picker.dart';
import '../../../auth/presentation/screens/woman_verification_screen.dart';
import '../../../user_settings/presentation/screens/settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  AppThemePalette get palette => ThemeService().palette;

  bool _isEditing = false;
  bool _isSafetyKeyRevealed = false;
  bool _isDeleting = false;

  late TextEditingController _nameCtrl;
  late TextEditingController _ageCtrl;
  late TextEditingController _dobCtrl;
  late TextEditingController _organizationCtrl;
  late TextEditingController _roleOrDegreeCtrl;
  late TextEditingController _heightCtrl;
  late TextEditingController _emergencyNotesCtrl;
  late TextEditingController _medicalNotesCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _homeAddressCtrl;
  late TextEditingController _photoUrlCtrl;
  late TextEditingController _usernameCtrl;
  late TextEditingController _bioCtrl;
  late TextEditingController _websiteCtrl;
  late String _bloodGroup;
  late String _occupationType;
  late int _selectedAvatarIndex;
  String? _customAvatarUrl;

  final List<String> _bloodGroups = ['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'];

  final List<Map<String, dynamic>> _avatars = [
    {'emoji': '🌸', 'color': Color(0xFFFF758C), 'label': 'Cherry Blossom'},
    {'emoji': '🎀', 'color': Color(0xFFFF6F91), 'label': 'Ribbon'},
    {'emoji': '💖', 'color': Color(0xFFE91E63), 'label': 'Heart'},
    {'emoji': '🦋', 'color': Color(0xFF00B4D8), 'label': 'Butterfly'},
    {'emoji': '✨', 'color': Color(0xFF845EC2), 'label': 'Magic Glow'},
    {'emoji': '👑', 'color': Color(0xFFFF9671), 'label': 'Princess'},
  ];

  final List<String> _photoPresets = [
    'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1517841905240-472988babdf9?w=150&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?w=150&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=150&auto=format&fit=crop&q=80',
  ];

  @override
  void initState() {
    super.initState();
    _initControllers();
  }

  void _initControllers() {
    final profile = AuthService().profile ?? UserProfile.defaultProfile();
    _nameCtrl = TextEditingController(text: profile.name);
    _dobCtrl = TextEditingController(text: profile.dateOfBirth);
    
    // Auto-derive age from DOB if present
    int initialAge = profile.age;
    if (profile.dateOfBirth.isNotEmpty) {
      initialAge = UserProfile.calculateAge(profile.dateOfBirth);
    }
    _ageCtrl = TextEditingController(text: initialAge > 0 ? initialAge.toString() : '');

    _occupationType = profile.occupationType.isNotEmpty ? profile.occupationType : 'student';
    _organizationCtrl = TextEditingController(text: profile.organization);
    _roleOrDegreeCtrl = TextEditingController(text: profile.roleOrDegree);

    _heightCtrl = TextEditingController(text: profile.height);
    _emergencyNotesCtrl = TextEditingController(text: profile.emergencyNotes);
    _medicalNotesCtrl = TextEditingController(text: profile.medicalNotes);
    _phoneCtrl = TextEditingController(text: profile.phone);
    _emailCtrl = TextEditingController(text: profile.email);
    _homeAddressCtrl = TextEditingController(text: profile.homeAddress);
    _photoUrlCtrl = TextEditingController(text: profile.avatarUrl ?? '');
    _usernameCtrl = TextEditingController(text: profile.username);
    _bioCtrl = TextEditingController(text: profile.bio);
    _websiteCtrl = TextEditingController(text: profile.websiteUrl);
    _bloodGroup = profile.bloodGroup.isNotEmpty ? profile.bloodGroup : 'O+';
    _selectedAvatarIndex = profile.avatarIndex;
    _customAvatarUrl = profile.avatarUrl;
    _bioCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _dobCtrl.dispose();
    _organizationCtrl.dispose();
    _roleOrDegreeCtrl.dispose();
    _heightCtrl.dispose();
    _emergencyNotesCtrl.dispose();
    _medicalNotesCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _homeAddressCtrl.dispose();
    _photoUrlCtrl.dispose();
    _usernameCtrl.dispose();
    _bioCtrl.dispose();
    _websiteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateOfBirth() async {
    DateTime initial = DateTime.now().subtract(const Duration(days: 365 * 20));
    if (_dobCtrl.text.isNotEmpty) {
      try {
        initial = DateTime.parse(_dobCtrl.text);
      } catch (_) {}
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1930),
      lastDate: DateTime.now(),
      helpText: 'SELECT DATE OF BIRTH',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppTheme.primaryPink(context),
              onPrimary: Colors.white,
              onSurface: AppTheme.textDark(context),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      final formatted = "${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
      setState(() {
        _dobCtrl.text = formatted;
        final calculatedAge = UserProfile.calculateAge(formatted);
        _ageCtrl.text = calculatedAge > 0 ? calculatedAge.toString() : '';
      });
    }
  }

  void _showCustomPhotoDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Change Profile Photo',
          style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 18),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Device Upload Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final photoBase64 = await DeviceImagePickerService.pickAndCompressImage();
                  if (photoBase64 != null) {
                    setState(() => _customAvatarUrl = photoBase64);
                    final current = AuthService().profile ?? UserProfile.defaultProfile();
                    await AuthService().updateProfile(current.copyWith(avatarUrl: photoBase64));
                    if (context.mounted) Navigator.pop(ctx);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryPink(context),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                icon: const Icon(Icons.file_upload_outlined, size: 18),
                label: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('📁 Upload from Device', style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 13)),
                    Text('Max 2 MB • Auto-compressed', style: GoogleFonts.urbanist(fontSize: 10, color: Colors.white70)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            Text(
              'Or enter web image URL:',
              style: GoogleFonts.urbanist(fontSize: 12.5, color: AppTheme.textMuted(context), fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _photoUrlCtrl,
              decoration: InputDecoration(
                hintText: 'https://example.com/photo.jpg',
                hintStyle: GoogleFonts.urbanist(fontSize: 13),
                filled: true,
                fillColor: const Color(0xFFFAFAFA),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            if (_customAvatarUrl != null && _customAvatarUrl!.isNotEmpty) ...[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    setState(() => _customAvatarUrl = null);
                    final current = AuthService().profile ?? UserProfile.defaultProfile();
                    await AuthService().updateProfile(current.copyWith(clearAvatarUrl: true));
                    if (context.mounted) Navigator.pop(ctx);
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFD32F2F),
                    side: const BorderSide(color: Color(0xFFFFCDD2)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 16, color: Color(0xFFD32F2F)),
                  label: Text('✕ Remove Photo (Use Emoji Avatar)', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 12)),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700)),
          ),
          ElevatedButton(
            onPressed: () async {
              final url = _photoUrlCtrl.text.trim();
              if (url.isNotEmpty) {
                setState(() => _customAvatarUrl = url);
                final current = AuthService().profile ?? UserProfile.defaultProfile();
                await AuthService().updateProfile(current.copyWith(avatarUrl: url));
              }
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryPink(context),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
            ),
            child: Text('Use Photo', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  void _showProfilePreviewModal(UserProfile profile) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final occText = profile.organization.isNotEmpty
            ? (profile.occupationType == 'student'
                ? 'Student at ${profile.organization}'
                : 'Working at ${profile.organization}')
            : '';

        return Container(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            boxShadow: [AppTheme.shadowSoft(context)],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 4.5,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Public Peer Preview',
                    style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 18, color: AppTheme.textDark(context)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F5E9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.remove_red_eye_outlined, size: 12, color: Color(0xFF2E7D32)),
                        const SizedBox(width: 4),
                        Text('What peers see', style: GoogleFonts.urbanist(fontSize: 11, fontWeight: FontWeight.w800, color: const Color(0xFF2E7D32))),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAF7F9),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFF0D5DD)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        UserAvatarView(
                          avatarUrl: _customAvatarUrl,
                          avatarIndex: _selectedAvatarIndex,
                          size: 60,
                          borderColor: AppTheme.primaryPink(context),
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
                                      _nameCtrl.text.isNotEmpty ? _nameCtrl.text : profile.name,
                                      style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 17, color: AppTheme.textDark(context)),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(Icons.verified_user_rounded, color: Color(0xFF2E7D32), size: 16),
                                ],
                              ),
                              Text(
                                '@${_usernameCtrl.text.isNotEmpty ? _usernameCtrl.text.replaceAll('@', '') : profile.username} • Verified Peer',
                                style: GoogleFonts.urbanist(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.primaryPink(context)),
                              ),
                              if (occText.isNotEmpty)
                                Text(
                                  occText,
                                  style: GoogleFonts.urbanist(fontSize: 11.5, fontWeight: FontWeight.w700, color: const Color(0xFF455A64)),
                                ),
                              Text(
                                'Blood: $_bloodGroup • Age: ${_ageCtrl.text.isNotEmpty ? "${_ageCtrl.text} yrs" : "Not set"}',
                                style: GoogleFonts.urbanist(fontSize: 11.5, color: AppTheme.textMuted(context)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _bioCtrl.text.isNotEmpty ? _bioCtrl.text : 'PyRaksha verified peer.',
                        style: GoogleFonts.urbanist(fontSize: 12.5, color: AppTheme.textDark(context)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '🔒 Private keys, phone numbers, and full home address are NEVER shown to public peers.',
                textAlign: TextAlign.center,
                style: GoogleFonts.urbanist(fontSize: 11, color: AppTheme.textMuted(context), height: 1.3),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _saveProfileChanges() async {
    final current = AuthService().profile ?? UserProfile.defaultProfile();
    final dobText = _dobCtrl.text.trim();
    int computedAge = int.tryParse(_ageCtrl.text.trim()) ?? 0;
    if (dobText.isNotEmpty) {
      computedAge = UserProfile.calculateAge(dobText);
    }

    // Smart +91 prefix handling for phone number
    String finalPhone = _phoneCtrl.text.trim();
    if (finalPhone.isNotEmpty) {
      // Remove any existing +91 or 0 prefix to standardize
      String cleaned = finalPhone.replaceAll(RegExp(r'^(\+91\s?|0)'), '');
      if (cleaned.length >= 10) {
        finalPhone = '+91 $cleaned';
      }
    } else {
      finalPhone = current.phone;
    }

    final updated = current.copyWith(
      name: _nameCtrl.text.trim().isNotEmpty ? _nameCtrl.text.trim() : current.name,
      dateOfBirth: dobText,
      age: computedAge,
      occupationType: _occupationType,
      organization: _organizationCtrl.text.trim(),
      roleOrDegree: _roleOrDegreeCtrl.text.trim(),
      height: _heightCtrl.text.trim().isNotEmpty ? _heightCtrl.text.trim() : current.height,
      phone: finalPhone,
      email: _emailCtrl.text.trim().isNotEmpty ? _emailCtrl.text.trim() : current.email,
      homeAddress: _homeAddressCtrl.text.trim().isNotEmpty ? _homeAddressCtrl.text.trim() : current.homeAddress,
      bloodGroup: _bloodGroup,
      avatarIndex: _selectedAvatarIndex,
      avatarUrl: _customAvatarUrl ?? current.avatarUrl,
      clearAvatarUrl: false,
      emergencyNotes: _emergencyNotesCtrl.text.trim(),
      medicalNotes: _medicalNotesCtrl.text.trim(),
      username: _usernameCtrl.text.trim().isNotEmpty ? _usernameCtrl.text.trim().replaceAll('@', '') : current.username,
      bio: _bioCtrl.text.trim(),
      websiteUrl: _websiteCtrl.text.trim(),
    );

    await AuthService().updateProfile(updated);
    if (mounted) {
      setState(() => _isEditing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "✓ Safety Dossier & Profile Saved!",
            style: GoogleFonts.urbanist(fontWeight: FontWeight.w700),
          ),
          backgroundColor: AppTheme.primaryPink(context),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _handleSignOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Log Out of PyRaksha?',
          style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 18),
        ),
        content: Text(
          'Your active background monitoring and safety network will be paused until you sign back in.',
          style: GoogleFonts.urbanist(fontSize: 13, color: AppTheme.textMuted(context)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryPink(context),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
            ),
            child: Text('Log Out', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
      await AuthService().signOut();
    }
  }

  Future<void> _handleDeleteAccount() async {
    final profile = AuthService().profile ?? UserProfile.defaultProfile();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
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
        content: Text(
          'Are you sure you want to permanently erase ${profile.name}\'s profile and emergency data?',
          style: GoogleFonts.urbanist(fontSize: 13, color: AppTheme.textMuted(context)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD32F2F),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
            ),
            child: Text('Erase All', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isDeleting = true);
      final success = await AuthService().deleteAccount(confirmationKey: 'DELETE');
      if (mounted) {
        setState(() => _isDeleting = false);
        if (success) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemeMode>(
      valueListenable: ThemeService().themeModeNotifier,
      builder: (context, themeMode, _) {
        final palette = ThemeService.getPalette(themeMode);

        return ValueListenableBuilder<UserProfile?>(
          valueListenable: AuthService().currentUser,
          builder: (context, user, _) {
            final currentProfile = user ?? UserProfile.defaultProfile();

            return Scaffold(
              backgroundColor: palette.bgPrimary,
              appBar: AppBar(
                backgroundColor: palette.surfaceCard.withValues(alpha: 0.94),
                elevation: 0,
                leading: IconButton(
                  icon: Icon(Icons.arrow_back_ios_rounded, color: palette.textTitle, size: 20),
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    Navigator.pop(context);
                  },
                ),
                title: Text(
                  'Safety Dossier & Profile',
                  style: GoogleFonts.urbanist(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: palette.textTitle,
                  ),
                ),
                centerTitle: true,
                actions: [
                  IconButton(
                    icon: Icon(Icons.settings_outlined, color: palette.textTitle, size: 22),
                    tooltip: 'Settings',
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      Navigator.push(context, SmoothPageRoute(page: const SettingsScreen()));
                    },
                  ),
                  IconButton(
                    icon: Icon(
                      _isEditing ? Icons.check_circle_rounded : Icons.edit_note_rounded,
                      color: palette.primaryAccent,
                      size: 26,
                    ),
                    tooltip: _isEditing ? 'Save Changes' : 'Edit Dossier',
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      if (_isEditing) {
                        _saveProfileChanges();
                      } else {
                        setState(() => _isEditing = true);
                      }
                    },
                  ),
                  const SizedBox(width: 4),
                ],
              ),
              body: AnimatedPinkGradientBackground(
                child: SafeArea(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. HERO IDENTITY CARD
                        _buildHeroIdentityCard(currentProfile),

                        const SizedBox(height: 18),

                        // 2. LOST PHONE / EMERGENCY RESCUE DOSSIER BADGE
                        _buildLostPhoneRescueCard(currentProfile),

                        const SizedBox(height: 18),

                        // 3. AVATAR & PHOTO PICKER (Shown in edit mode)
                        if (_isEditing) ...[
                          _buildAvatarSelector(),
                          const SizedBox(height: 18),
                        ],

                        // 4. DATE OF BIRTH & QUICK VITALS
                        _buildDobAndVitalsSection(currentProfile),

                        const SizedBox(height: 18),

                        // 5. AFFILIATION & OCCUPATION (Student at / Working at)
                        _buildOccupationSection(currentProfile),

                        const SizedBox(height: 18),

                        // 6. MEDICAL & EMERGENCY DOSSIER
                        _buildMedicalDossierSection(currentProfile),

                        const SizedBox(height: 18),

                        // 7. SECURITY & CONTACT KEYS
                        _buildSecuritySection(currentProfile),

                        const SizedBox(height: 18),

                        // 8. LOCATION & PRIVACY SETTINGS
                        _buildLocationPrivacySection(currentProfile),

                        const SizedBox(height: 24),

                        // 9. ACTION BUTTONS & DANGER ZONE
                        _buildAccountActionsSection(),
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

  // --- 1. HERO IDENTITY CARD ---
  Widget _buildHeroIdentityCard(UserProfile profile) {
    final bool isVerified = profile.isVerifiedWoman;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.surfaceCard.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [palette.cardShadow],
        border: Border.all(color: palette.cardBorder, width: 1.2),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Avatar View (Supports custom photo & emoji)
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  if (!_isEditing) {
                    setState(() => _isEditing = true);
                  }
                },
                child: Stack(
                  children: [
                    UserAvatarView(
                      avatarUrl: _customAvatarUrl,
                      avatarIndex: _selectedAvatarIndex,
                      size: 74,
                      borderColor: palette.primaryAccent,
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: palette.primaryAccent,
                          shape: BoxShape.circle,
                          border: Border.all(color: palette.surfaceCard, width: 2),
                        ),
                        child: const Icon(Icons.edit, size: 12, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_isEditing) ...[
                      TextField(
                        controller: _nameCtrl,
                        style: GoogleFonts.urbanist(fontSize: 18, fontWeight: FontWeight.w900, color: palette.textTitle),
                        decoration: InputDecoration(
                          isDense: true,
                          labelText: 'Public Display Name',
                          labelStyle: TextStyle(color: palette.textMuted),
                          contentPadding: const EdgeInsets.symmetric(vertical: 4),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _usernameCtrl,
                        style: GoogleFonts.urbanist(fontSize: 14, fontWeight: FontWeight.w700, color: palette.primaryAccent),
                        decoration: InputDecoration(
                          isDense: true,
                          prefixText: '@',
                          prefixStyle: TextStyle(color: palette.primaryAccent),
                          labelText: 'Username Handle',
                          labelStyle: TextStyle(color: palette.textMuted),
                          contentPadding: const EdgeInsets.symmetric(vertical: 4),
                        ),
                      ),
                    ] else ...[
                      Text(
                        profile.name.isNotEmpty ? profile.name : 'User',
                        style: GoogleFonts.urbanist(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: palette.textTitle,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '@${profile.username.isNotEmpty ? profile.username : 'user'} • PyRaksha Member',
                        style: GoogleFonts.urbanist(
                          fontSize: 12,
                          color: palette.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Public Bio
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: palette.bgPrimary.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: palette.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Public Safety Bio', style: GoogleFonts.urbanist(fontSize: 11.5, fontWeight: FontWeight.w800, color: palette.textMuted)),
                    if (_isEditing)
                      Text(
                        '${_bioCtrl.text.length} / 150',
                        style: GoogleFonts.urbanist(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: _bioCtrl.text.length > 150 ? const Color(0xFFD32F2F) : palette.primaryAccent,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                if (_isEditing)
                  TextField(
                    controller: _bioCtrl,
                    maxLength: 150,
                    maxLines: 2,
                    style: GoogleFonts.urbanist(fontSize: 13, color: palette.textTitle),
                    decoration: InputDecoration(
                      hintText: 'Brief note for trusted peers and responders...',
                      hintStyle: TextStyle(color: palette.textMuted),
                      border: InputBorder.none,
                      counterText: '',
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  )
                else
                  Text(
                    profile.bio.isNotEmpty ? profile.bio : 'Verified citizen on PyRaksha safety network.',
                    style: GoogleFonts.urbanist(fontSize: 12.5, color: palette.textTitle, height: 1.25),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Profile Preview Modal Button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppTheme.primaryPink(context), width: 1.2),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(vertical: 8),
              ),
              onPressed: () => _showProfilePreviewModal(profile),
              icon: Icon(Icons.visibility_outlined, size: 16, color: AppTheme.primaryPink(context)),
              label: Text('Preview Public Peer Card 👁️', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 12.5, color: AppTheme.primaryPink(context))),
            ),
          ),
          const SizedBox(height: 12),

          // Verified Woman Citizen Badge or Verify Action Button
          if (isVerified)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFE8F5E9), Color(0xFFC8E6C9)],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFA5D6A7)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.verified_user_rounded, color: Color(0xFF2E7D32), size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Verified Woman Citizen',
                          style: GoogleFonts.urbanist(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF1B5E20),
                          ),
                        ),
                        Text(
                          'Facial Liveness & Biometric Safeguard Active',
                          style: GoogleFonts.urbanist(
                            fontSize: 10.5,
                            color: const Color(0xFF2E7D32),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  SmoothPageRoute(page: const WomanVerificationScreen()),
                );
              },
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFFFCC80)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: Color(0xFFE65100), size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Unverified Account (Tap to Scan Selfie)',
                            style: GoogleFonts.urbanist(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFFE65100),
                            ),
                          ),
                          Text(
                            'Complete facial selfie scan to unlock verified badge & peer safety.',
                            style: GoogleFonts.urbanist(
                              fontSize: 10.5,
                              color: const Color(0xFFBF360C),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFFE65100), size: 14),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // --- 2. LOST PHONE / EMERGENCY RESCUE DOSSIER CARD ---
  Widget _buildLostPhoneRescueCard(UserProfile profile) {
    final contacts = LovedOnesService().contacts;
    final primaryContact = contacts.isNotEmpty ? contacts.first : null;
    final affiliationText = profile.organization.isNotEmpty
        ? (profile.occupationType == 'student'
            ? '🎓 Student at ${profile.organization} ${profile.roleOrDegree.isNotEmpty ? "(${profile.roleOrDegree})" : ""}'
            : '💼 Working at ${profile.organization} ${profile.roleOrDegree.isNotEmpty ? "(${profile.roleOrDegree})" : ""}')
        : 'Affiliation not set yet (Tap Edit Dossier)';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF8E1), Color(0xFFFFECB3)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFFFD54F), width: 1.3),
        boxShadow: [AppTheme.shadowSoft(context)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: Color(0xFFFFA000),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.phone_android_rounded, color: Colors.white, size: 16),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Lost Phone / Emergency Finder Info',
                  style: GoogleFonts.urbanist(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF5D4037),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'IF FOUND',
                  style: GoogleFonts.urbanist(fontSize: 10, fontWeight: FontWeight.w900, color: const Color(0xFFE65100)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'If this phone is found, please return to owner or contact emergency guardian:',
            style: GoogleFonts.urbanist(fontSize: 11.5, color: const Color(0xFF4E342E), height: 1.3),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFFE082)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.person_pin_rounded, color: Color(0xFFE65100), size: 16),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Owner: ${profile.name.isNotEmpty ? profile.name : "Registered PyRaksha User"}',
                        style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 13, color: AppTheme.textDark(context)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.school_rounded, color: Color(0xFF795548), size: 16),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        affiliationText,
                        style: GoogleFonts.urbanist(fontWeight: FontWeight.w700, fontSize: 12, color: const Color(0xFF424242)),
                      ),
                    ),
                  ],
                ),
                if (primaryContact != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.contact_emergency_rounded, color: Color(0xFFD32F2F), size: 16),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Guardian: ${primaryContact.name} (${primaryContact.relation}) • ${primaryContact.phone}',
                          style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 12, color: const Color(0xFFD32F2F)),
                        ),
                      ),
                    ],
                  ),
                ] else if (profile.phone.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.phone_rounded, color: Color(0xFF2E7D32), size: 16),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Owner Phone: ${profile.phone}',
                          style: GoogleFonts.urbanist(fontWeight: FontWeight.w700, fontSize: 12, color: const Color(0xFF2E7D32)),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- 3. AVATAR & PHOTO SELECTOR ---
  Widget _buildAvatarSelector() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surfaceCard.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.cardBorder),
        boxShadow: [palette.cardShadow],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Change Profile Photo',
                style: GoogleFonts.urbanist(fontSize: 13, fontWeight: FontWeight.w800, color: palette.textTitle),
              ),
              TextButton.icon(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  _showCustomPhotoDialog();
                },
                icon: Icon(Icons.link_rounded, size: 16, color: palette.primaryAccent),
                label: Text(
                  'Custom URL',
                  style: GoogleFonts.urbanist(fontSize: 12, fontWeight: FontWeight.w800, color: palette.primaryAccent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text('Preset portraits:', style: GoogleFonts.urbanist(fontSize: 11.5, color: palette.textMuted, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Row(
            children: List.generate(_photoPresets.length, (idx) {
              final url = _photoPresets[idx];
              final isSel = _customAvatarUrl == url;
              return Padding(
                padding: const EdgeInsets.only(right: 10),
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _customAvatarUrl = url);
                  },
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: isSel ? palette.primaryAccent : Colors.transparent, width: 2.5),
                    ),
                    child: ClipOval(child: Image.network(url, fit: BoxFit.cover)),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          Text('Or emoji avatars:', style: GoogleFonts.urbanist(fontSize: 11.5, color: palette.textMuted, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(_avatars.length, (idx) {
              final item = _avatars[idx];
              final isSelected = _selectedAvatarIndex == idx && _customAvatarUrl == null;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _selectedAvatarIndex = idx;
                    _customAvatarUrl = null;
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: (item['color'] as Color).withValues(alpha: isSelected ? 0.3 : 0.1),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? palette.primaryAccent : Colors.transparent,
                      width: 2.5,
                    ),
                  ),
                  child: Center(
                    child: Text(item['emoji'] as String, style: const TextStyle(fontSize: 19)),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  // --- 4. DOB & QUICK VITALS ---
  Widget _buildDobAndVitalsSection(UserProfile profile) {
    final dobText = profile.dateOfBirth.isNotEmpty ? profile.dateOfBirth : 'Tap to set DOB';
    final calculatedAge = profile.dateOfBirth.isNotEmpty
        ? UserProfile.calculateAge(profile.dateOfBirth)
        : profile.age;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.surfaceCard.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [palette.cardShadow],
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.cake_rounded, color: palette.primaryAccent, size: 20),
              const SizedBox(width: 8),
              Text(
                'Personal Vitals & Date of Birth',
                style: GoogleFonts.urbanist(fontSize: 15, fontWeight: FontWeight.w800, color: palette.textTitle),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Date of Birth & Auto-Calculated Age Row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: palette.bgPrimary.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: palette.cardBorder),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: palette.primaryAccent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.calendar_today_rounded, color: palette.primaryAccent, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Date of Birth (Auto-Calculates Age)', style: GoogleFonts.urbanist(fontSize: 11, color: palette.textMuted, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      if (_isEditing)
                        InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            _pickDateOfBirth();
                          },
                          child: Row(
                            children: [
                              Text(
                                _dobCtrl.text.isNotEmpty ? _dobCtrl.text : 'Pick Date 📅',
                                style: GoogleFonts.urbanist(fontSize: 14, fontWeight: FontWeight.w800, color: palette.primaryAccent),
                              ),
                              const SizedBox(width: 6),
                              Icon(Icons.edit_calendar_rounded, size: 16, color: palette.primaryAccent),
                            ],
                          ),
                        )
                      else
                        Text(
                          dobText,
                          style: GoogleFonts.urbanist(fontSize: 14, fontWeight: FontWeight.w800, color: palette.textTitle),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: palette.primaryAccent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      Text(
                        _isEditing
                            ? (_ageCtrl.text.isNotEmpty ? '${_ageCtrl.text} yrs' : '--')
                            : (calculatedAge > 0 ? '$calculatedAge yrs' : 'Not set'),
                        style: GoogleFonts.urbanist(fontSize: 13, fontWeight: FontWeight.w900, color: palette.primaryAccent),
                      ),
                      Text('AGE', style: GoogleFonts.urbanist(fontSize: 9, fontWeight: FontWeight.w900, color: palette.primaryAccent)),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Blood Group & Height
          Row(
            children: [
              // Blood Group
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                  decoration: BoxDecoration(
                    color: palette.bgPrimary.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: palette.cardBorder),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.bloodtype_rounded, color: Color(0xFFE53935), size: 20),
                      const SizedBox(height: 4),
                      if (_isEditing)
                        DropdownButton<String>(
                          value: _bloodGroup,
                          isDense: true,
                          dropdownColor: palette.surfaceCard,
                          underline: const SizedBox(),
                          items: _bloodGroups
                              .map((bg) => DropdownMenuItem(
                                    value: bg,
                                    child: Text(bg, style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 13, color: palette.textTitle)),
                                  ))
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              HapticFeedback.selectionClick();
                              setState(() => _bloodGroup = val);
                            }
                          },
                        )
                      else
                        Text(
                          profile.bloodGroup.isNotEmpty ? profile.bloodGroup : 'O+',
                          style: GoogleFonts.urbanist(fontSize: 15, fontWeight: FontWeight.w900, color: const Color(0xFFC62828)),
                        ),
                      Text('Blood Group', style: GoogleFonts.urbanist(fontSize: 10.5, color: palette.textMuted)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // Height
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                  decoration: BoxDecoration(
                    color: palette.bgPrimary.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: palette.cardBorder),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.height_rounded, color: palette.primaryAccent, size: 20),
                      const SizedBox(height: 4),
                      if (_isEditing)
                        SizedBox(
                          width: 80,
                          child: TextField(
                            controller: _heightCtrl,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.urbanist(fontSize: 12.5, fontWeight: FontWeight.w800, color: palette.textTitle),
                            decoration: InputDecoration(
                              isDense: true,
                              hintText: "5'4\"",
                              hintStyle: TextStyle(color: palette.textMuted),
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        )
                      else
                        Text(
                          profile.height.isNotEmpty ? profile.height : 'Not set',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.urbanist(fontSize: 13.5, fontWeight: FontWeight.w900, color: palette.textTitle),
                        ),
                      Text('Height', style: GoogleFonts.urbanist(fontSize: 10.5, color: palette.textMuted)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- 5. AFFILIATION & OCCUPATION (Student at / Working at) ---
  Widget _buildOccupationSection(UserProfile profile) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.surfaceCard.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [palette.cardShadow],
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.badge_rounded, color: palette.primaryAccent, size: 20),
              const SizedBox(width: 8),
              Text(
                'Affiliation & Workplace / College',
                style: GoogleFonts.urbanist(fontSize: 15, fontWeight: FontWeight.w800, color: palette.textTitle),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Student vs Working Toggle
          if (_isEditing) ...[
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _occupationType = 'student');
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: _occupationType == 'student' ? palette.primaryAccent : palette.bgPrimary,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _occupationType == 'student' ? palette.primaryAccent : palette.cardBorder,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '🎓 Student at',
                        style: GoogleFonts.urbanist(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: _occupationType == 'student' ? Colors.white : palette.textTitle,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _occupationType = 'working');
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: _occupationType == 'working' ? palette.primaryAccent : palette.bgPrimary,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _occupationType == 'working' ? palette.primaryAccent : palette.cardBorder,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '💼 Working at',
                        style: GoogleFonts.urbanist(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: _occupationType == 'working' ? Colors.white : palette.textTitle,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              _occupationType == 'student' ? 'College / University / School Name:' : 'Company / Workplace / Organization:',
              style: GoogleFonts.urbanist(fontSize: 11.5, fontWeight: FontWeight.w700, color: palette.textMuted),
            ),
            const SizedBox(height: 4),
            TextField(
              controller: _organizationCtrl,
              style: GoogleFonts.urbanist(fontSize: 13, fontWeight: FontWeight.w700, color: palette.textTitle),
              decoration: InputDecoration(
                isDense: true,
                hintText: _occupationType == 'student' ? 'e.g. SAKEC Mumbai / Harvard' : 'e.g. Google / TCS / Infosys',
                hintStyle: TextStyle(color: palette.textMuted),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _occupationType == 'student' ? 'Course / Major / Degree:' : 'Designation / Department / Role:',
              style: GoogleFonts.urbanist(fontSize: 11.5, fontWeight: FontWeight.w700, color: palette.textMuted),
            ),
            const SizedBox(height: 4),
            TextField(
              controller: _roleOrDegreeCtrl,
              style: GoogleFonts.urbanist(fontSize: 13, fontWeight: FontWeight.w700, color: palette.textTitle),
              decoration: InputDecoration(
                isDense: true,
                hintText: _occupationType == 'student' ? 'e.g. B.Tech IT (3rd Year)' : 'e.g. Software Engineer / Consultant',
                hintStyle: TextStyle(color: palette.textMuted),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: palette.bgPrimary.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: palette.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        profile.occupationType == 'student' ? '🎓 Student at' : '💼 Working at',
                        style: GoogleFonts.urbanist(fontSize: 13, fontWeight: FontWeight.w900, color: palette.primaryAccent),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    profile.organization.isNotEmpty ? profile.organization : 'Not specified yet',
                    style: GoogleFonts.urbanist(fontSize: 15, fontWeight: FontWeight.w800, color: palette.textTitle),
                  ),
                  if (profile.roleOrDegree.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      profile.roleOrDegree,
                      style: GoogleFonts.urbanist(fontSize: 12.5, fontWeight: FontWeight.w600, color: palette.textMuted),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // --- 6. MEDICAL & EMERGENCY DOSSIER ---
  Widget _buildMedicalDossierSection(UserProfile profile) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.surfaceCard.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [palette.cardShadow],
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.medical_services_rounded, color: palette.primaryAccent, size: 20),
              const SizedBox(width: 8),
              Text(
                'Emergency & Medical Notes',
                style: GoogleFonts.urbanist(fontSize: 15, fontWeight: FontWeight.w800, color: palette.textTitle),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text('First-Responder Instructions:', style: GoogleFonts.urbanist(fontSize: 11.5, fontWeight: FontWeight.w700, color: palette.textMuted)),
          const SizedBox(height: 4),
          if (_isEditing)
            TextField(
              controller: _emergencyNotesCtrl,
              maxLines: 2,
              style: GoogleFonts.urbanist(fontSize: 13, color: palette.textTitle),
              decoration: InputDecoration(
                isDense: true,
                hintText: 'e.g. Inhaler in bag, notify mother',
                hintStyle: TextStyle(color: palette.textMuted),
              ),
            )
          else
            Text(
              profile.emergencyNotes.isNotEmpty ? profile.emergencyNotes : 'No special instructions listed.',
              style: GoogleFonts.urbanist(fontSize: 13, fontWeight: FontWeight.w600, color: palette.textTitle),
            ),
          const SizedBox(height: 12),
          Text('Allergies & Medical History:', style: GoogleFonts.urbanist(fontSize: 11.5, fontWeight: FontWeight.w700, color: palette.textMuted)),
          const SizedBox(height: 4),
          if (_isEditing)
            TextField(
              controller: _medicalNotesCtrl,
              maxLines: 2,
              style: GoogleFonts.urbanist(fontSize: 13, color: palette.textTitle),
              decoration: InputDecoration(
                isDense: true,
                hintText: 'e.g. Penicillin allergy',
                hintStyle: TextStyle(color: palette.textMuted),
              ),
            )
          else
            Text(
              profile.medicalNotes.isNotEmpty ? profile.medicalNotes : 'No known allergies or medical complications.',
              style: GoogleFonts.urbanist(fontSize: 13, fontWeight: FontWeight.w600, color: palette.textTitle),
            ),
        ],
      ),
    );
  }

  // --- 7. SECURITY & CREDENTIALS ---
  Widget _buildSecuritySection(UserProfile profile) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.surfaceCard.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [palette.cardShadow],
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lock_rounded, color: palette.primaryAccent, size: 20),
              const SizedBox(width: 8),
              Text(
                'Security & Contact Keys',
                style: GoogleFonts.urbanist(fontSize: 15, fontWeight: FontWeight.w800, color: palette.textTitle),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Phone Number:', style: GoogleFonts.urbanist(fontSize: 12.5, color: palette.textMuted)),
              if (_isEditing)
                SizedBox(
                  width: 170,
                  child: TextField(
                    controller: _phoneCtrl,
                    style: GoogleFonts.urbanist(fontSize: 13, fontWeight: FontWeight.w700, color: palette.textTitle),
                    decoration: InputDecoration(isDense: true, contentPadding: EdgeInsets.zero, hintText: '+91 98765 43210', hintStyle: TextStyle(color: palette.textMuted)),
                  ),
                )
              else
                Text(profile.phone.isNotEmpty ? profile.phone : 'Not set', style: GoogleFonts.urbanist(fontSize: 13, fontWeight: FontWeight.w700, color: palette.textTitle)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Email Address:', style: GoogleFonts.urbanist(fontSize: 12.5, color: palette.textMuted)),
              if (_isEditing)
                SizedBox(
                  width: 190,
                  child: TextField(
                    controller: _emailCtrl,
                    style: GoogleFonts.urbanist(fontSize: 13, fontWeight: FontWeight.w700, color: palette.textTitle),
                    decoration: InputDecoration(isDense: true, contentPadding: EdgeInsets.zero, hintText: 'user@example.com', hintStyle: TextStyle(color: palette.textMuted)),
                  ),
                )
              else
                Text(profile.email.isNotEmpty ? profile.email : 'Not set', style: GoogleFonts.urbanist(fontSize: 13, fontWeight: FontWeight.w700, color: palette.textTitle)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Stealth Safety Key:', style: GoogleFonts.urbanist(fontSize: 12.5, color: palette.textMuted)),
              Row(
                children: [
                  Text(
                    _isSafetyKeyRevealed ? profile.safetyKey : '••••',
                    style: GoogleFonts.urbanist(fontSize: 15, fontWeight: FontWeight.w900, color: palette.primaryAccent, letterSpacing: 2),
                  ),
                  IconButton(
                    icon: Icon(
                      _isSafetyKeyRevealed ? Icons.visibility_off : Icons.visibility,
                      color: palette.primaryAccent,
                      size: 18,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() => _isSafetyKeyRevealed = !_isSafetyKeyRevealed);
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- 8. LOCATION & PRIVACY SETTINGS ---
  Widget _buildLocationPrivacySection(UserProfile profile) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.surfaceCard.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [palette.cardShadow],
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.location_on_rounded, color: palette.primaryAccent, size: 20),
              const SizedBox(width: 8),
              Text(
                'Safe Zone Home Perimeter',
                style: GoogleFonts.urbanist(fontSize: 15, fontWeight: FontWeight.w800, color: palette.textTitle),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text('Home Safe Area:', style: GoogleFonts.urbanist(fontSize: 11.5, fontWeight: FontWeight.w700, color: palette.textMuted)),
          const SizedBox(height: 4),
          if (_isEditing)
            TextField(
              controller: _homeAddressCtrl,
              style: GoogleFonts.urbanist(fontSize: 13, color: palette.textTitle),
              decoration: InputDecoration(isDense: true, hintText: 'e.g. MG Road, Bangalore', hintStyle: TextStyle(color: palette.textMuted)),
            )
          else
            Text(
              profile.homeAddress.isNotEmpty ? profile.homeAddress : 'Not set',
              style: GoogleFonts.urbanist(fontSize: 13, fontWeight: FontWeight.w700, color: palette.textTitle),
            ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: palette.bgPrimary.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: palette.cardBorder),
            ),
            child: Row(
              children: [
                Icon(Icons.privacy_tip_outlined, color: palette.primaryAccent, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '24h Loved Ones Notification scanner deletes all non-contact records automatically.',
                    style: GoogleFonts.urbanist(fontSize: 11.5, color: palette.textTitle, height: 1.25),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- 9. ACTION BUTTONS & DANGER ZONE ---
  Widget _buildAccountActionsSection() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 50,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: palette.primaryAccent, width: 1.5),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
            ),
            onPressed: () {
              HapticFeedback.mediumImpact();
              _handleSignOut();
            },
            icon: Icon(Icons.logout_rounded, color: palette.primaryAccent, size: 20),
            label: Text(
              'Log Out Session',
              style: GoogleFonts.urbanist(color: palette.primaryAccent, fontWeight: FontWeight.w800, fontSize: 14),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF5F5),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFFFCDD2), width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: Color(0xFFD32F2F), size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Danger Zone: Wipe All Data',
                    style: GoogleFonts.urbanist(fontSize: 14, fontWeight: FontWeight.w800, color: const Color(0xFFD32F2F)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Permanently wipe your account, verified woman shield, emergency dossier, and cloud evidence records.',
                style: GoogleFonts.urbanist(fontSize: 11.5, color: const Color(0xFF9E3A3A), height: 1.25),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD32F2F),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                  ),
                  onPressed: _isDeleting ? null : () {
                    HapticFeedback.heavyImpact();
                    _handleDeleteAccount();
                  },
                  icon: _isDeleting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.delete_forever_rounded, color: Colors.white, size: 20),
                  label: Text(
                    _isDeleting ? 'Erasing Everything...' : 'Delete PyRaksha Account',
                    style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, color: Colors.white, fontSize: 13.5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
