import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/services/theme_service.dart';
import '../../../../core/widgets/animated_pink_gradient_background.dart';

class DigitalShieldScreen extends StatefulWidget {
  const DigitalShieldScreen({super.key});

  @override
  State<DigitalShieldScreen> createState() => _DigitalShieldScreenState();
}

class _DigitalShieldScreenState extends State<DigitalShieldScreen> {
  AppThemePalette get palette => ThemeService().palette;

  final Map<String, bool> _securityChecklist = {
    'Turn off continuous location access for social media apps': false,
    'Enable 2-Step Verification with Authenticator app': true,
    'Review active logged-in devices on WhatsApp & Instagram': false,
    'Disable Bluetooth & AirDrop auto-discovery in public transit': false,
    'Check app permissions for hidden background microphone access': true,
  };

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemeMode>(
      valueListenable: ThemeService().themeModeNotifier,
      builder: (context, mode, _) {
        return Scaffold(
          backgroundColor: palette.bgPrimary,
          appBar: AppBar(
            backgroundColor: palette.surfaceCard.withValues(alpha: 0.94),
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: palette.textTitle, size: 20),
              onPressed: () {
                HapticFeedback.lightImpact();
                Navigator.pop(context);
              },
            ),
            title: Text(
              'Digital Shield • Cyber Safety',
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
                  // Banner
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0052D4), Color(0xFF4364F7), Color(0xFF6FB1FC)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [palette.cardShadow],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: const BoxDecoration(
                                color: Colors.white24,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.security_rounded, color: Colors.white, size: 24),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Cyber Self-Defense Hub',
                                style: GoogleFonts.urbanist(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Immediate recourse for cyberstalking, non-consensual media, blackmail, and online harassment.',
                          style: GoogleFonts.urbanist(color: Colors.white.withValues(alpha: 0.90), fontSize: 12.5, height: 1.35),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // 1. ONE-TAP EMERGENCY TAKEDOWNS
                  Text('1. Immediate Takedown Protocols', style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 16, color: palette.textTitle)),
                  const SizedBox(height: 10),

                  _buildTakedownCard(
                    title: '🛡️ National Cyber Crime Portal (1930)',
                    desc: 'Official Govt of India portal for filing cyber harassment, morphing, and extortion complaints. dial 1930 for financial/cyber fraud.',
                    buttonLabel: 'Open CyberCrime.gov.in',
                    url: 'https://cybercrime.gov.in',
                  ),
                  const SizedBox(height: 10),

                  _buildTakedownCard(
                    title: '⚡ StopNCII (Non-Consensual Media Prevention)',
                    desc: 'Creates a secure cryptographic hash on your device to block non-consensual intimate images from being uploaded to Instagram, Facebook, and partner platforms.',
                    buttonLabel: 'Open StopNCII.org',
                    url: 'https://stopncii.org',
                  ),

                  const SizedBox(height: 24),

                  // 2. DIGITAL FOOTPRINT & STALKERWARE CHECKLIST
                  Text('2. Stalkerware & Privacy Audit', style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 16, color: palette.textTitle)),
                  const SizedBox(height: 10),

                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: palette.surfaceCard.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [palette.cardShadow],
                      border: Border.all(color: palette.cardBorder),
                    ),
                    child: Column(
                      children: _securityChecklist.keys.map((key) {
                        final isChecked = _securityChecklist[key]!;
                        return CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            key,
                            style: GoogleFonts.urbanist(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: isChecked ? palette.textMuted : palette.textTitle,
                              decoration: isChecked ? TextDecoration.lineThrough : null,
                            ),
                          ),
                          value: isChecked,
                          activeColor: palette.primaryAccent,
                          onChanged: (v) {
                            HapticFeedback.selectionClick();
                            setState(() => _securityChecklist[key] = v ?? false);
                          },
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTakedownCard({
    required String title,
    required String desc,
    required String buttonLabel,
    required String url,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.surfaceCard.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [palette.cardShadow],
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 15.5, color: palette.textTitle)),
          const SizedBox(height: 6),
          Text(desc, style: GoogleFonts.urbanist(fontSize: 12.5, color: palette.textMuted, height: 1.35)),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: ElevatedButton(
              onPressed: () async {
                HapticFeedback.lightImpact();
                final uri = Uri.parse(url);
                if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0052D4),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(buttonLabel, style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }
}
