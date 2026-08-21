import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/services/theme_service.dart';
import '../../../../core/widgets/animated_pink_gradient_background.dart';

class BureaucracyFlowchartScreen extends StatefulWidget {
  const BureaucracyFlowchartScreen({super.key});

  @override
  State<BureaucracyFlowchartScreen> createState() => _BureaucracyFlowchartScreenState();
}

class _BureaucracyFlowchartScreenState extends State<BureaucracyFlowchartScreen> {
  AppThemePalette get palette => ThemeService().palette;

  int _selectedScenario = 0;
  int _currentStep = 0;
  final Map<int, int> _userAnswers = {};

  final List<Map<String, dynamic>> _scenarios = [
    {
      'title': '👁️ I am Being Stalked',
      'subtitle': 'Physical following, transit monitoring, or unwanted messages',
      'steps': [
        {
          'question': 'Step 1: Is the perpetrator currently within your physical vicinity?',
          'options': [
            {'label': 'Yes, I feel in immediate physical danger right now', 'risk': 'high'},
            {'label': 'No, but they follow my routine or message me repeatedly', 'risk': 'medium'},
          ],
        },
        {
          'question': 'Step 2: Do you have recorded evidence (dates, timestamps, vehicle plates, screenshots)?',
          'options': [
            {'label': 'Yes, I have logs or messages saved', 'action': 'evidence_ready'},
            {'label': 'No, I have not logged them yet', 'action': 'start_logging'},
          ],
        },
        {
          'question': 'Step 3: Have you explicitly communicated a clear refusal / disinterest?',
          'options': [
            {'label': 'Yes, refusal was communicated and ignored', 'legal': 'bns_354d'},
            {'label': 'No, I have not confronted them out of fear', 'legal': 'safe_refusal'},
          ],
        },
      ],
      'recommendations': [
        '🚨 Immediate Action: Move to a well-lit public space or nearest Safe Haven. Trigger PyRaksha 15s SOS if pursued.',
        '📝 Evidence Step: Use the Encrypted Black Box Vault to log transit license plates, timestamps, and photos.',
        '⚖️ Legal Action: File a Zero FIR under Section 354D at ANY police station. Police are legally mandated to register the complaint without jurisdictional delay.',
      ],
    },
    {
      'title': '🏢 Workplace Harassment (POSH)',
      'subtitle': 'Unwelcome remarks, inappropriate conduct, or quid-pro-quo coercion',
      'steps': [
        {
          'question': 'Step 1: Does your organization have 10 or more employees?',
          'options': [
            {'label': 'Yes, an Internal Committee (ICC) must legally exist', 'type': 'icc'},
            {'label': 'No / I am a contractor / Unorganized sector', 'type': 'lcc'},
          ],
        },
        {
          'question': 'Step 2: Did the incident occur within the last 3 months?',
          'options': [
            {'label': 'Yes, within the 90-day statutory window', 'time': 'valid'},
            {'label': 'No, it occurred more than 3 months ago', 'time': 'extension'},
          ],
        },
        {
          'question': 'Step 3: Do you have emails, chats, or colleague witnesses?',
          'options': [
            {'label': 'Yes, documented electronically', 'doc': 'strong'},
            {'label': 'No, it was strictly verbal in private', 'doc': 'statement'},
          ],
        },
      ],
      'recommendations': [
        '📄 Step 1: Submit 6 copies of a written complaint to the ICC Presiding Officer within 90 days of the incident.',
        '🛡️ Protection: You can request interim relief (paid leave up to 3 months or transfer of respondent) during inquiry.',
        '⚖️ Step 3: If your workplace lacks an ICC, file directly with the District Local Complaints Committee (LCC).',
      ],
    },
    {
      'title': '📱 Cyber Harassment & Blackmail',
      'subtitle': 'Non-consensual media, morphing, extortion, or fake profiles',
      'steps': [
        {
          'question': 'Step 1: Are you being threatened with private media / intimate photos?',
          'options': [
            {'label': 'Yes, active extortion or non-consensual sharing threat', 'urgency': 'critical'},
            {'label': 'No, persistent abusive comments or impersonation', 'urgency': 'harassment'},
          ],
        },
        {
          'question': 'Step 2: Have you taken screenshots of URLs, profiles, and chats?',
          'options': [
            {'label': 'Yes, full URL links and message logs preserved', 'doc': 'complete'},
            {'label': 'No, but the content is still live', 'doc': 'preserve_now'},
          ],
        },
        {
          'question': 'Step 3: Have you reported the content on the host social platform?',
          'options': [
            {'label': 'Yes, reported for non-consensual media violation', 'status': 'reported'},
            {'label': 'No, I do not know how to request emergency takedown', 'status': 'guide_needed'},
          ],
        },
      ],
      'recommendations': [
        '🛑 Do NOT Pay Ransom: Paying extortionists never guarantees deletion and often invites larger demands.',
        '🌐 File at CyberCrime Portal: Submit emergency complaint at cybercrime.gov.in (dial 1930) under "Women & Child Crime".',
        '⚡ StopNCII Takedown: Generate a non-intrusive media hash on StopNCII.org to prevent image dissemination across Meta, Instagram, and major platforms.',
      ],
    },
  ];

  @override
  Widget build(BuildContext context) {
    final scenario = _scenarios[_selectedScenario];
    final steps = scenario['steps'] as List<dynamic>;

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
              'The Bureaucracy Guide',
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
                  // Scenario Selector
                  Text(
                    'Select Action Blueprint:',
                    style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 15.5, color: palette.textTitle),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: List.generate(_scenarios.length, (idx) {
                        final s = _scenarios[idx];
                        final isSel = _selectedScenario == idx;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              s['title'] as String,
                              style: GoogleFonts.urbanist(
                                fontWeight: FontWeight.w800,
                                color: isSel ? Colors.white : palette.textTitle,
                              ),
                            ),
                            selected: isSel,
                            selectedColor: palette.primaryAccent,
                            backgroundColor: palette.surfaceCard,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(color: isSel ? palette.primaryAccent : palette.cardBorder),
                            ),
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _selectedScenario = idx;
                                _currentStep = 0;
                                _userAnswers.clear();
                              });
                            },
                          ),
                        );
                      }),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Flowchart Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: palette.surfaceCard.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [palette.cardShadow],
                      border: Border.all(color: palette.cardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          scenario['title'] as String,
                          style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 18, color: palette.textTitle),
                        ),
                        Text(
                          scenario['subtitle'] as String,
                          style: GoogleFonts.urbanist(fontSize: 12.5, color: palette.textMuted),
                        ),
                        const SizedBox(height: 16),

                        // Step Progress Indicator
                        Row(
                          children: List.generate(steps.length, (idx) {
                            final isDone = idx < _currentStep;
                            final isCurrent = idx == _currentStep;
                            return Expanded(
                              child: Container(
                                height: 6,
                                margin: EdgeInsets.only(right: idx == steps.length - 1 ? 0 : 6),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  color: isDone
                                      ? const Color(0xFF4CAF50)
                                      : isCurrent
                                          ? palette.primaryAccent
                                          : palette.cardBorder,
                                ),
                              ),
                            );
                          }),
                        ),

                        const SizedBox(height: 20),

                        if (_currentStep < steps.length) ...[
                          // Step Question
                          Text(
                            steps[_currentStep]['question'] as String,
                            style: GoogleFonts.urbanist(
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                              color: palette.textTitle,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Options
                          Column(
                            children: List.generate((steps[_currentStep]['options'] as List<dynamic>).length, (optIdx) {
                              final opt = steps[_currentStep]['options'][optIdx];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: InkWell(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() {
                                      _userAnswers[_currentStep] = optIdx;
                                      _currentStep++;
                                    });
                                  },
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: palette.bgPrimary.withValues(alpha: 0.8),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: palette.cardBorder),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: palette.primaryAccent.withValues(alpha: 0.15),
                                          ),
                                          child: Icon(Icons.arrow_forward_rounded, size: 14, color: palette.primaryAccent),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            opt['label'] as String,
                                            style: GoogleFonts.urbanist(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13,
                                              color: palette.textTitle,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ] else ...[
                          // Final Tailored Action Plan
                          Row(
                            children: [
                              const Icon(Icons.check_circle_rounded, color: Color(0xFF4CAF50), size: 24),
                              const SizedBox(width: 8),
                              Text(
                                'Tailored Legal Action Blueprint',
                                style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 16, color: palette.textTitle),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          Column(
                            children: (scenario['recommendations'] as List<String>).map((rec) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: palette.bgPrimary.withValues(alpha: 0.8),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: palette.cardBorder),
                                  ),
                                  child: Text(
                                    rec,
                                    style: GoogleFonts.urbanist(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                      color: palette.textTitle,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),

                          const SizedBox(height: 14),

                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    HapticFeedback.lightImpact();
                                    setState(() {
                                      _currentStep = 0;
                                      _userAnswers.clear();
                                    });
                                  },
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: palette.primaryAccent,
                                    side: BorderSide(color: palette.primaryAccent),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                  ),
                                  icon: const Icon(Icons.refresh_rounded, size: 16),
                                  label: Text(
                                    'Restart Flowchart',
                                    style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 12),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () async {
                                    HapticFeedback.mediumImpact();
                                    final url = Uri.parse('tel:181');
                                    if (await canLaunchUrl(url)) await launchUrl(url);
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: palette.primaryAccent,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                  ),
                                  icon: const Icon(Icons.call_rounded, size: 16),
                                  label: Text(
                                    'Dial 181 Legal Help',
                                    style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 12),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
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
}
