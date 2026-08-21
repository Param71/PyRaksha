import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:record/record.dart';
import '../theme/app_theme.dart';

enum AppPermissionType {
  location,
  microphone,
  notifications,
  camera,
}

class PermissionGuardService {
  /// Checks if permission is granted without showing any UI.
  static Future<bool> isPermissionGranted(AppPermissionType type) async {
    switch (type) {
      case AppPermissionType.location:
        final permission = await Geolocator.checkPermission();
        return permission == LocationPermission.always || permission == LocationPermission.whileInUse;

      case AppPermissionType.microphone:
        final recorder = AudioRecorder();
        return await recorder.hasPermission();

      case AppPermissionType.notifications:
      case AppPermissionType.camera:
        return true; // Web / browser permissive fallback
    }
  }

  /// Ensures permission is granted. If not granted, shows a beautiful permission dialog.
  /// If already granted, returns true silently without showing any popup.
  static Future<bool> ensurePermission(
    BuildContext context, {
    required AppPermissionType type,
    String? customReason,
  }) async {
    final bool granted = await isPermissionGranted(type);
    if (granted) return true;

    if (!context.mounted) return false;

    // Show modern permission dialog
    final bool? userAccepted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _PermissionDialog(type: type, customReason: customReason),
    );

    if (userAccepted == true) {
      return await _requestNativePermission(type);
    }
    return false;
  }

  static Future<bool> _requestNativePermission(AppPermissionType type) async {
    switch (type) {
      case AppPermissionType.location:
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        return permission == LocationPermission.always || permission == LocationPermission.whileInUse;

      case AppPermissionType.microphone:
        final recorder = AudioRecorder();
        return await recorder.hasPermission();

      case AppPermissionType.notifications:
      case AppPermissionType.camera:
        return true;
    }
  }
}

class _PermissionDialog extends StatelessWidget {
  final AppPermissionType type;
  final String? customReason;

  const _PermissionDialog({
    required this.type,
    this.customReason,
  });

  @override
  Widget build(BuildContext context) {
    IconData icon;
    String title;
    String description;
    Color accentColor;

    switch (type) {
      case AppPermissionType.location:
        icon = Icons.location_on_rounded;
        title = 'Location Permission Required';
        description = customReason ??
            'PyRaksha needs continuous GPS access to calculate live coordinates for Emergency SOS alerts, 1km transit mesh, and safe home geofencing.';
        accentColor = AppTheme.primaryPink(context);
        break;

      case AppPermissionType.microphone:
        icon = Icons.mic_rounded;
        title = 'Microphone Access Required';
        description = customReason ??
            'PyRaksha needs microphone access to securely record 15-second background audio evidence during SOS emergencies and save to your Black Box Vault.';
        accentColor = const Color(0xFFE53935);
        break;

      case AppPermissionType.notifications:
        icon = Icons.notifications_active_rounded;
        title = 'Notification Access Required';
        description = customReason ??
            'Enable notifications to receive instant loved ones messages, emergency transit alerts, and safe return confirmations.';
        accentColor = const Color(0xFF8E24AA);
        break;

      case AppPermissionType.camera:
        icon = Icons.camera_alt_rounded;
        title = 'Camera Access Required';
        description = customReason ??
            'Camera access is required for Woman Citizen selfie verification and emergency evidence snapshots.';
        accentColor = const Color(0xFF0288D1);
        break;
    }

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      backgroundColor: Colors.white,
      contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: accentColor, size: 36),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.urbanist(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: AppTheme.textDark(context),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            description,
            textAlign: TextAlign.center,
            style: GoogleFonts.urbanist(
              fontSize: 13,
              color: AppTheme.textMuted(context),
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF9F9F9),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFEEEEEE)),
            ),
            child: Row(
              children: [
                const Icon(Icons.shield_outlined, color: Color(0xFF2E7D32), size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '🔒 AES-256 Encrypted • Zero Data Safe Guarantee',
                    style: GoogleFonts.urbanist(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF2E7D32),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        Row(
          children: [
            Expanded(
              child: TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(
                  'Not Now',
                  style: GoogleFonts.urbanist(fontWeight: FontWeight.w700, color: AppTheme.textMuted(context)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: Text(
                  'Allow Access',
                  style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 13),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
