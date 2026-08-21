import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/theme_service.dart';
import '../../../../core/transitions/smooth_page_route.dart';
import '../../../../core/widgets/animated_pink_gradient_background.dart';
import 'bureaucracy_flowchart_screen.dart';

class RightsResourcesScreen extends StatefulWidget {
  const RightsResourcesScreen({super.key});

  @override
  State<RightsResourcesScreen> createState() => _RightsResourcesScreenState();
}

class _RightsResourcesScreenState extends State<RightsResourcesScreen> {
  AppThemePalette get palette => ThemeService().palette;
  String _activeTab = 'Legal Rights';

  final List<Map<String, String>> _legalRights = [
    {
      'title': '📜 Right to Zero FIR',
      'section': 'Section 154 CrPC / BNS',
      'summary': 'You can register an FIR at ANY police station in India, regardless of where the incident took place. The station cannot refuse jurisdiction.',
      'action': 'If refused, report immediately to the Superintendent of Police or submit via National Cyber Crime portal.',
    },
    {
      'title': '🛡️ Right to Virtual / In-Camera Privacy',
      'section': 'Section 164(5A) CrPC',
      'summary': 'Statements by female survivors must be recorded privately by a female magistrate or female officer, free of public onlookers.',
      'action': 'You have the legal right to demand the presence of a female police official before making your statement.',
    },
    {
      'title': '🌙 Night-Time Arrest Safeguard',
      'section': 'Section 46(4) CrPC',
      'summary': 'Women cannot be arrested between sunset and sunrise, except in extraordinary circumstances with prior written permission of a judicial magistrate.',
      'action': 'Quote Section 46(4) CrPC if detained during night hours without a female officer and judicial warrant.',
    },
    {
      'title': '⚖️ Free Legal Aid Shield',
      'section': 'Legal Services Authorities Act',
      'summary': 'Every female citizen is entitled to completely free legal assistance and government-appointed advocates through DLSA (District Legal Services Authority).',
      'action': 'Dial national legal aid helpline 15100 or approach your nearest District Court DLSA front office.',
    },
  ];

  final List<Map<String, String>> _helplines = [
    {'icon': '🚨', 'name': 'National Emergency', 'number': '112', 'desc': 'Integrated Police, Fire & Medical dispatch'},
    {'icon': '🌸', 'name': 'Women Helpline (India)', 'number': '181', 'desc': '24/7 National distress & safety hotline for women'},
    {'icon': '👮‍♀️', 'name': 'National Commission for Women', 'number': '7827170170', 'desc': 'NCW 24/7 violence & harassment redressal helpline'},
    {'icon': '💻', 'name': 'National Cyber Crime Help', 'number': '1930', 'desc': 'Immediate financial fraud & cyber extortion takedown'},
    {'icon': '👶', 'name': 'Childline India', 'number': '1098', 'desc': 'Emergency support for minors & adolescent girls'},
  ];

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
              'Rights & Legal Resources',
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
                  // Interactive Flowchart Banner
                  InkWell(
                    onTap: () {
                      HapticFeedback.mediumImpact();
                      Navigator.push(context, SmoothPageRoute(page: const BureaucracyFlowchartScreen()));
                    },
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFEE2A7B), Color(0xFFFF6F91)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [AppTheme.shadowPink(context)],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: const BoxDecoration(
                              color: Colors.white24,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.account_tree_rounded, color: Colors.white, size: 26),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'The Bureaucracy Guide ➔',
                                  style: GoogleFonts.urbanist(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Interactive 3-step action flowcharts for stalking, cyber threats & workplace issues.',
                                  style: GoogleFonts.urbanist(color: Colors.white.withValues(alpha: 0.90), fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Tab Selector
                  Row(
                    children: ['Legal Rights', 'Verified Helplines'].map((tab) {
                      final isSel = _activeTab == tab;
                      return Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: FilterChip(
                          selected: isSel,
                          showCheckmark: false,
                          label: Text(
                            tab,
                            style: GoogleFonts.urbanist(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: isSel ? Colors.white : palette.textTitle,
                            ),
                          ),
                          backgroundColor: palette.surfaceCard,
                          selectedColor: palette.primaryAccent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(color: isSel ? palette.primaryAccent : palette.cardBorder),
                          ),
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            setState(() => _activeTab = tab);
                          },
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 16),

                  if (_activeTab == 'Legal Rights') ...[
                    Text(
                      'India-First Constitutional & Criminal Protections',
                      style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 15.5, color: palette.textTitle),
                    ),
                    const SizedBox(height: 12),
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _legalRights.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (ctx, idx) => _buildLegalCard(_legalRights[idx]),
                    ),
                  ] else ...[
                    Text(
                      'Emergency & Specialized Support Helplines',
                      style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 15.5, color: palette.textTitle),
                    ),
                    const SizedBox(height: 12),
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _helplines.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (ctx, idx) => _buildHelplineCard(_helplines[idx]),
                    ),
                  ],
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLegalCard(Map<String, String> item) {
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                item['title']!,
                style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 15.5, color: palette.textTitle),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: palette.primaryAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  item['section']!,
                  style: GoogleFonts.urbanist(fontSize: 10.5, fontWeight: FontWeight.w800, color: palette.primaryAccent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            item['summary']!,
            style: GoogleFonts.urbanist(fontSize: 13, color: palette.textTitle, height: 1.35),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: palette.bgPrimary.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: palette.cardBorder),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('💡', style: TextStyle(fontSize: 14)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Actionable Step: ${item['action']!}',
                    style: GoogleFonts.urbanist(fontSize: 12, fontWeight: FontWeight.w700, color: palette.primaryAccent),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHelplineCard(Map<String, String> item) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surfaceCard.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [palette.cardShadow],
        border: Border.all(color: palette.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: palette.primaryAccent.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Text(item['icon']!, style: const TextStyle(fontSize: 20)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['name']!,
                  style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 14.5, color: palette.textTitle),
                ),
                const SizedBox(height: 2),
                Text(
                  item['desc']!,
                  style: GoogleFonts.urbanist(fontSize: 11.5, color: palette.textMuted),
                ),
              ],
            ),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              HapticFeedback.lightImpact();
              final url = Uri.parse('tel:${item['number']!}');
              if (await canLaunchUrl(url)) await launchUrl(url);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: palette.primaryAccent,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            icon: const Icon(Icons.call_rounded, size: 14),
            label: Text(
              item['number']!,
              style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
