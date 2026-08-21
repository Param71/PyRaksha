import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/models/user_profile.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/widgets/user_avatar_view.dart';
import '../../../../core/utils/device_image_picker.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _safetyKeyController = TextEditingController();
  final TextEditingController _homeAddressController = TextEditingController();
  final TextEditingController _emergencyNotesController = TextEditingController();
  final TextEditingController _medicalNotesController = TextEditingController();
  final TextEditingController _photoUrlController = TextEditingController();

  String _selectedBloodGroup = 'O+';
  final List<String> _bloodGroups = ['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'];

  int _selectedRadiusM = 500;
  final List<int> _radiusOptions = [300, 500, 1000, 2000];

  int _selectedAvatarIndex = 0;
  String? _customAvatarUrl;

  final List<Map<String, dynamic>> _avatars = [
    {'emoji': '🌸', 'color': Color(0xFFFF758C)},
    {'emoji': '🎀', 'color': Color(0xFFFF6F91)},
    {'emoji': '💖', 'color': Color(0xFFE91E63)},
    {'emoji': '🦋', 'color': Color(0xFF00B4D8)},
    {'emoji': '✨', 'color': Color(0xFF845EC2)},
    {'emoji': '👑', 'color': Color(0xFFFF9671)},
  ];

  final List<String> _photoPresets = [
    'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1517841905240-472988babdf9?w=150&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?w=150&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=150&auto=format&fit=crop&q=80',
  ];

  bool _obscureSafetyKey = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final pending = AuthService().pendingProfile;
    if (pending != null) {
      _nameController.text = pending.name;
      _selectedAvatarIndex = pending.avatarIndex;
      _customAvatarUrl = pending.avatarUrl;
      _photoUrlController.text = pending.avatarUrl ?? '';
      if (pending.age > 0) _ageController.text = pending.age.toString();
      if (pending.height.isNotEmpty) _heightController.text = pending.height;
      if (pending.safetyKey.isNotEmpty) _safetyKeyController.text = pending.safetyKey;
      if (pending.homeAddress.isNotEmpty) _homeAddressController.text = pending.homeAddress;
      if (pending.emergencyNotes.isNotEmpty) _emergencyNotesController.text = pending.emergencyNotes;
      if (pending.medicalNotes.isNotEmpty) _medicalNotesController.text = pending.medicalNotes;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _heightController.dispose();
    _safetyKeyController.dispose();
    _homeAddressController.dispose();
    _emergencyNotesController.dispose();
    _medicalNotesController.dispose();
    _photoUrlController.dispose();
    super.dispose();
  }

  void _showPhotoUrlDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Add Custom Profile Photo',
          style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 18),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter image URL or paste photo link:',
              style: GoogleFonts.urbanist(fontSize: 13, color: AppTheme.textMuted(context)),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _photoUrlController,
              decoration: InputDecoration(
                hintText: 'https://example.com/photo.jpg',
                hintStyle: GoogleFonts.urbanist(fontSize: 13),
                filled: true,
                fillColor: const Color(0xFFFAFAFA),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700)),
          ),
          ElevatedButton(
            onPressed: () {
              final url = _photoUrlController.text.trim();
              if (url.isNotEmpty) {
                setState(() => _customAvatarUrl = url);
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

  Future<void> _handleFinalizeProfile() async {
    setState(() => _isSaving = true);

    final pending = AuthService().pendingProfile ?? UserProfile.defaultProfile();
    final updatedProfile = pending.copyWith(
      name: _nameController.text.trim().isNotEmpty ? _nameController.text.trim() : (pending.name.isNotEmpty ? pending.name : 'User'),
      age: int.tryParse(_ageController.text.trim()) ?? (pending.age > 0 ? pending.age : 0),
      height: _heightController.text.trim().isNotEmpty ? _heightController.text.trim() : pending.height,
      safetyKey: _safetyKeyController.text.trim().isNotEmpty ? _safetyKeyController.text.trim() : pending.safetyKey,
      homeAddress: _homeAddressController.text.trim().isNotEmpty ? _homeAddressController.text.trim() : pending.homeAddress,
      homeRadiusM: _selectedRadiusM,
      bloodGroup: _selectedBloodGroup,
      avatarIndex: _selectedAvatarIndex,
      avatarUrl: _customAvatarUrl,
      emergencyNotes: _emergencyNotesController.text.trim(),
      medicalNotes: _medicalNotesController.text.trim(),
      isVerifiedWoman: pending.isVerifiedWoman,
      onboardingStep: 'complete',
    );

    await AuthService().finalizeOnboarding(updatedProfile);

    setState(() => _isSaving = false);

    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Welcome to PyRaksha, ${updatedProfile.name}! ❤️ ${updatedProfile.isVerifiedWoman ? "Verified Shield Active." : ""}',
            style: GoogleFonts.urbanist(fontWeight: FontWeight.w700),
          ),
          backgroundColor: AppTheme.primaryPink(context),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = AuthService().pendingProfile;
    final bool isVerified = pending?.isVerifiedWoman ?? false;

    return Scaffold(
      backgroundColor: const Color(0xFFFDF4F7),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppTheme.textDark(context), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isVerified
                      ? const Color(0xFFE8F5E9)
                      : AppTheme.primaryPink(context).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: isVerified ? Border.all(color: const Color(0xFFA5D6A7)) : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isVerified ? Icons.verified_rounded : Icons.favorite_rounded,
                      color: isVerified ? const Color(0xFF2E7D32) : AppTheme.primaryPink(context),
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isVerified ? 'Verified Woman Shield Active' : 'Step 3 of 3: Safety Dossier',
                      style: GoogleFonts.urbanist(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: isVerified ? const Color(0xFF1B5E20) : AppTheme.primaryPink(context),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              Text(
                'Personalize & Calibrate',
                style: GoogleFonts.urbanist(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.textDark(context),
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'This info appears in "It’s You" and is shared with first-responders & trusted loved ones during SOS alerts.',
                style: GoogleFonts.urbanist(
                  fontSize: 13,
                  color: AppTheme.textMuted(context),
                  height: 1.3,
                ),
              ),

              const SizedBox(height: 22),

              // 1. Choose Profile Picture or Avatar
              Text(
                '1. Profile Photo & Avatar',
                style: GoogleFonts.urbanist(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textDark(context),
                ),
              ),
              const SizedBox(height: 10),

              // Main Avatar Display + Custom Photo Trigger
              Row(
                children: [
                  UserAvatarView(
                    avatarUrl: _customAvatarUrl,
                    avatarIndex: _selectedAvatarIndex,
                    size: 68,
                    borderColor: AppTheme.primaryPink(context),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ElevatedButton.icon(
                              onPressed: () async {
                                final photoBase64 = await DeviceImagePickerService.pickAndCompressImage();
                                if (photoBase64 != null) {
                                  setState(() => _customAvatarUrl = photoBase64);
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.primaryPink(context),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              ),
                              icon: const Icon(Icons.file_upload_outlined, size: 16),
                              label: Text(
                                '📁 Upload Device Photo (Max 2MB)',
                                style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 12),
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: _showPhotoUrlDialog,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.primaryPink(context),
                                side: BorderSide(color: AppTheme.primaryPink(context), width: 1.2),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              ),
                              icon: const Icon(Icons.link_rounded, size: 16),
                              label: Text(
                                'Photo URL',
                                style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                        if (_customAvatarUrl != null) ...[
                          const SizedBox(height: 6),
                          GestureDetector(
                            onTap: () => setState(() => _customAvatarUrl = null),
                            child: Text(
                              '✕ Remove custom photo (use emoji)',
                              style: GoogleFonts.urbanist(fontSize: 11, color: const Color(0xFFD32F2F), fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // Preset Photo Choices
              Text(
                'Or choose a preset portrait:',
                style: GoogleFonts.urbanist(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textMuted(context)),
              ),
              const SizedBox(height: 6),
              Row(
                children: List.generate(_photoPresets.length, (idx) {
                  final url = _photoPresets[idx];
                  final isSelected = _customAvatarUrl == url;
                  return Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: GestureDetector(
                      onTap: () => setState(() => _customAvatarUrl = url),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected ? AppTheme.primaryPink(context) : Colors.transparent,
                            width: 2.5,
                          ),
                        ),
                        child: ClipOval(
                          child: Image.network(url, width: 44, height: 44, fit: BoxFit.cover),
                        ),
                      ),
                    ),
                  );
                }),
              ),

              const SizedBox(height: 14),

              // Aesthetic Emoji Choices
              Text(
                'Or choose an illustrated emoji avatar:',
                style: GoogleFonts.urbanist(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textMuted(context)),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(_avatars.length, (idx) {
                  final item = _avatars[idx];
                  final isSelected = _selectedAvatarIndex == idx && _customAvatarUrl == null;
                  return GestureDetector(
                    onTap: () => setState(() {
                      _selectedAvatarIndex = idx;
                      _customAvatarUrl = null;
                    }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: (item['color'] as Color).withValues(alpha: isSelected ? 0.28 : 0.10),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? AppTheme.primaryPink(context) : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          item['emoji'] as String,
                          style: const TextStyle(fontSize: 20),
                        ),
                      ),
                    ),
                  );
                }),
              ),

              const SizedBox(height: 22),

              // Preferred Name
              Text(
                'Preferred Name',
                style: GoogleFonts.urbanist(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.textDark(context)),
              ),
              const SizedBox(height: 6),
              _buildInputContainer(
                child: TextField(
                  controller: _nameController,
                  style: GoogleFonts.urbanist(fontSize: 14.5, fontWeight: FontWeight.w800),
                  decoration: InputDecoration(
                    hintText: 'e.g. Ananya',
                    prefixIcon: Icon(Icons.badge_outlined, color: AppTheme.primaryPink(context), size: 20),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // 2. Vicinity Safe Zone Setup (§3.3)
              Text(
                '2. Safe Zone Vicinity & Geofence Radius',
                style: GoogleFonts.urbanist(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppTheme.textDark(context)),
              ),
              const SizedBox(height: 6),
              _buildInputContainer(
                child: TextField(
                  controller: _homeAddressController,
                  style: GoogleFonts.urbanist(fontSize: 13.5, fontWeight: FontWeight.w700),
                  decoration: InputDecoration(
                    hintText: 'e.g. MG Road, Bangalore',
                    prefixIcon: Icon(Icons.home_outlined, color: AppTheme.primaryPink(context), size: 20),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text('Safe Perimeter: ', style: GoogleFonts.urbanist(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textMuted(context))),
                  const SizedBox(width: 8),
                  ..._radiusOptions.map((rad) {
                    final isSel = _selectedRadiusM == rad;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text('${rad}m'),
                        selected: isSel,
                        onSelected: (val) {
                          if (val) setState(() => _selectedRadiusM = rad);
                        },
                        selectedColor: AppTheme.primaryPink(context),
                        backgroundColor: Colors.white,
                        labelStyle: GoogleFonts.urbanist(fontSize: 11.5, fontWeight: FontWeight.w800, color: isSel ? Colors.white : AppTheme.textDark(context)),
                        visualDensity: VisualDensity.compact,
                      ),
                    );
                  }),
                ],
              ),

              const SizedBox(height: 18),

              // 3. Stealth Safety Key (§3.3)
              Text(
                '3. Stealth 4-Digit Safety Key (Used for Disarm & Wipes)',
                style: GoogleFonts.urbanist(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppTheme.textDark(context)),
              ),
              const SizedBox(height: 6),
              _buildInputContainer(
                child: TextField(
                  controller: _safetyKeyController,
                  obscureText: _obscureSafetyKey,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  style: GoogleFonts.urbanist(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 2),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: '7788',
                    prefixIcon: Icon(Icons.key_rounded, color: AppTheme.primaryPink(context), size: 20),
                    suffixIcon: IconButton(
                      icon: Icon(_obscureSafetyKey ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: AppTheme.primaryPink(context), size: 18),
                      onPressed: () => setState(() => _obscureSafetyKey = !_obscureSafetyKey),
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // 4. Blood Group Chips
              Text(
                '4. Blood Group',
                style: GoogleFonts.urbanist(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppTheme.textDark(context)),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _bloodGroups.map((bg) {
                  final isSelected = _selectedBloodGroup == bg;
                  return ChoiceChip(
                    label: Text(bg),
                    selected: isSelected,
                    onSelected: (val) {
                      if (val) setState(() => _selectedBloodGroup = bg);
                    },
                    selectedColor: AppTheme.primaryPink(context),
                    backgroundColor: Colors.white,
                    side: BorderSide(color: isSelected ? AppTheme.primaryPink(context) : const Color(0xFFF0D5DD)),
                    labelStyle: GoogleFonts.urbanist(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: isSelected ? Colors.white : AppTheme.textDark(context),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 18),

              // Age & Height Row
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Age', style: GoogleFonts.urbanist(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.textDark(context))),
                        const SizedBox(height: 6),
                        _buildInputContainer(
                          child: TextField(
                            controller: _ageController,
                            keyboardType: TextInputType.number,
                            style: GoogleFonts.urbanist(fontSize: 14.5, fontWeight: FontWeight.w800),
                            decoration: InputDecoration(
                              hintText: '22',
                              prefixIcon: Icon(Icons.cake_outlined, color: AppTheme.primaryPink(context), size: 20),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Height', style: GoogleFonts.urbanist(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.textDark(context))),
                        const SizedBox(height: 6),
                        _buildInputContainer(
                          child: TextField(
                            controller: _heightController,
                            style: GoogleFonts.urbanist(fontSize: 14.5, fontWeight: FontWeight.w800),
                            decoration: InputDecoration(
                              hintText: "5'4\" (163 cm)",
                              prefixIcon: Icon(Icons.height_rounded, color: AppTheme.primaryPink(context), size: 20),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // Emergency Instructions
              Text(
                '5. First-Responder Emergency Instructions',
                style: GoogleFonts.urbanist(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppTheme.textDark(context)),
              ),
              const SizedBox(height: 6),
              _buildInputContainer(
                child: TextField(
                  controller: _emergencyNotesController,
                  maxLines: 2,
                  style: GoogleFonts.urbanist(fontSize: 13, fontWeight: FontWeight.w600),
                  decoration: const InputDecoration(
                    hintText: 'e.g. Asthma inhaler in purse; Contact Mother first in SOS emergencies.',
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(14),
                  ),
                ),
              ),

              const SizedBox(height: 28),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _handleFinalizeProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE94B76),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shadowColor: const Color(0x66E94B76),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Complete Setup & Launch PyRaksha',
                              style: GoogleFonts.urbanist(fontSize: 16, fontWeight: FontWeight.w900),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward_rounded, size: 18),
                          ],
                        ),
                ),
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputContainer({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF0D5DD), width: 1.2),
        boxShadow: [AppTheme.shadowSoft(context)],
      ),
      child: child,
    );
  }
}
