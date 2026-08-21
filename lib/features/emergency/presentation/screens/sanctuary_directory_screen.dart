import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/services/theme_service.dart';
import '../../../../core/widgets/animated_pink_gradient_background.dart';

class SanctuaryDirectoryScreen extends StatefulWidget {
  final bool autoFocusSearch;
  const SanctuaryDirectoryScreen({super.key, this.autoFocusSearch = false});

  @override
  State<SanctuaryDirectoryScreen> createState() => _SanctuaryDirectoryScreenState();
}

class _SanctuaryDirectoryScreenState extends State<SanctuaryDirectoryScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  String _activeFilter = 'All';
  bool _onlyVerified = false;
  bool _only24x7 = false;
  bool _isLoadingResults = false;

  final List<String> _recentSearches = [
    'Zero FIR',
    'Trauma Counseling',
    'Kalyan',
    'Dr. Shalini',
    'Free Legal Aid',
  ];

  final List<Map<String, dynamic>> _directory = [
    {
      'name': 'Adv. Meera Deshmukh & Associates',
      'category': 'Pro-Bono Legal',
      'specialty': 'Zero FIR, Domestic Violence & POSH Litigation',
      'location': 'Thane Court & Virtual Consultations',
      'contact': '+91 98200 11223',
      'verified': true,
      'is24x7': false,
      'badge': 'Free Legal Aid',
      'icon': '⚖️',
    },
    {
      'name': 'iCall Psychosocial Helpline (TISS)',
      'category': 'Trauma Counseling',
      'specialty': 'Post-Trauma Support, Anxiety, Crisis First-Aid',
      'location': 'Pan-India 24/7 Telephone Counseling',
      'contact': '9152987821',
      'verified': true,
      'is24x7': true,
      'badge': 'TISS Verified',
      'icon': '🧠',
    },
    {
      'name': 'Dr. Shalini Rao, MD (OB-GYN)',
      'category': 'Judgment-Free Medical',
      'specialty': 'Emergency Care, Forensics & Non-Judgmental Consultation',
      'location': 'Kalyan West Medical Center',
      'contact': '+91 97690 99887',
      'verified': true,
      'is24x7': false,
      'badge': 'Vetted Clinic',
      'icon': '🩺',
    },
    {
      'name': 'Majlis Legal Centre for Women',
      'category': 'Pro-Bono Legal',
      'specialty': 'Women Rights Advocacy & Social Defense',
      'location': 'Mumbai & Thane Region',
      'contact': '+91 99202 41256',
      'verified': true,
      'is24x7': false,
      'badge': 'NGO Partner',
      'icon': '⚖️',
    },
    {
      'name': 'Vandrevala Foundation Helpline',
      'category': 'Trauma Counseling',
      'specialty': '24/7 Mental Health Emergency Response',
      'location': 'Toll-Free National Helpline',
      'contact': '9999666555',
      'verified': true,
      'is24x7': true,
      'badge': '24/7 Available',
      'icon': '🧠',
    },
    {
      'name': 'Sneha Crisis Intervention Centre',
      'category': 'Trauma Counseling',
      'specialty': 'Immediate shelter, psychological first aid & legal counseling',
      'location': 'Dharavi / Sion Center, Mumbai',
      'contact': '+91 98330 52684',
      'verified': true,
      'is24x7': true,
      'badge': 'Shelter Partner',
      'icon': '🏠',
    },
    {
      'name': 'National Commission for Women (NCW)',
      'category': 'Pro-Bono Legal',
      'specialty': 'Direct complaints, cyber cells & emergency escalation',
      'location': 'Pan-India 24/7 Emergency Line',
      'contact': '7827170170',
      'verified': true,
      'is24x7': true,
      'badge': 'Official Govt',
      'icon': '🏛️',
    },
  ];

  @override
  void initState() {
    super.initState();
    if (widget.autoFocusSearch) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _searchFocusNode.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    setState(() => _isLoadingResults = true);
    Future.delayed(const Duration(milliseconds: 180), () {
      if (mounted) setState(() => _isLoadingResults = false);
    });
  }

  void _showFilterBottomSheet(AppThemePalette palette) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
              decoration: BoxDecoration(
                color: palette.surfaceCard,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4.5,
                      decoration: BoxDecoration(
                        color: palette.textMuted.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Filter Directory',
                        style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 18, color: palette.textTitle),
                      ),
                      TextButton(
                        onPressed: () {
                          setSheetState(() {
                            _activeFilter = 'All';
                            _onlyVerified = false;
                            _only24x7 = false;
                          });
                          setState(() {});
                        },
                        child: Text('Reset', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, color: palette.primaryAccent)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text('Category', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 13, color: palette.textTitle)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['All', 'Pro-Bono Legal', 'Trauma Counseling', 'Judgment-Free Medical'].map((cat) {
                      final isSelected = _activeFilter == cat;
                      return ChoiceChip(
                        label: Text(cat),
                        selected: isSelected,
                        onSelected: (v) {
                          if (v) {
                            setSheetState(() => _activeFilter = cat);
                            setState(() {});
                          }
                        },
                        selectedColor: palette.primaryAccent.withValues(alpha: 0.15),
                        backgroundColor: palette.bgPrimary,
                        labelStyle: GoogleFonts.urbanist(
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                          color: isSelected ? palette.primaryAccent : palette.textMuted,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('24/7 Helplines Only', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700, fontSize: 13.5, color: palette.textTitle)),
                    value: _only24x7,
                    activeThumbColor: palette.primaryAccent,
                    onChanged: (v) {
                      setSheetState(() => _only24x7 = v);
                      setState(() {});
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Vetted Verified Providers Only', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700, fontSize: 13.5, color: palette.textTitle)),
                    value: _onlyVerified,
                    activeThumbColor: palette.primaryAccent,
                    onChanged: (v) {
                      setSheetState(() => _onlyVerified = v);
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: palette.primaryAccent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: () => Navigator.pop(ctx),
                      child: Text('Apply Filters', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, color: Colors.white, fontSize: 14)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemeMode>(
      valueListenable: ThemeService().themeModeNotifier,
      builder: (context, themeMode, _) {
        final palette = ThemeService.getPalette(themeMode);
        final bool isDark = palette.isDark;

        final query = _searchCtrl.text.trim().toLowerCase();
        final filtered = _directory.where((item) {
          if (_activeFilter != 'All' && item['category'] != _activeFilter) return false;
          if (_onlyVerified && item['verified'] != true) return false;
          if (_only24x7 && item['is24x7'] != true) return false;

          if (query.isNotEmpty) {
            final name = (item['name'] as String).toLowerCase();
            final spec = (item['specialty'] as String).toLowerCase();
            final loc = (item['location'] as String).toLowerCase();
            final cat = (item['category'] as String).toLowerCase();
            return name.contains(query) || spec.contains(query) || loc.contains(query) || cat.contains(query);
          }
          return true;
        }).toList();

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
              'The Sanctuary • Care Directory',
              style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 17.5, color: palette.textTitle),
            ),
          ),
          body: AnimatedPinkGradientBackground(
            child: Column(
              children: [
                // 1. STICKY SEARCH & FILTER HEADER
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  decoration: BoxDecoration(
                    color: palette.surfaceCard.withValues(alpha: 0.96),
                    border: Border(bottom: BorderSide(color: palette.cardBorder)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Search Bar with Auto-focus & Clear Button
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 44,
                              decoration: BoxDecoration(
                                color: palette.bgPrimary.withValues(alpha: 0.7),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: palette.cardBorder),
                              ),
                              child: TextField(
                                controller: _searchCtrl,
                                focusNode: _searchFocusNode,
                                style: GoogleFonts.urbanist(fontSize: 13.5, fontWeight: FontWeight.w700, color: palette.textTitle),
                                onChanged: _onSearchChanged,
                                decoration: InputDecoration(
                                  hintText: 'Search lawyers, doctors, trauma hotlines...',
                                  hintStyle: GoogleFonts.urbanist(fontSize: 12, color: palette.textMuted),
                                  prefixIcon: Icon(Icons.search_rounded, size: 20, color: palette.primaryAccent),
                                  suffixIcon: _searchCtrl.text.isNotEmpty
                                      ? IconButton(
                                          icon: Icon(Icons.close_rounded, size: 18, color: palette.textMuted),
                                          onPressed: () {
                                            _searchCtrl.clear();
                                            _onSearchChanged('');
                                          },
                                        )
                                      : null,
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(vertical: 11),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Filter Bottom Sheet Button
                          GestureDetector(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              _showFilterBottomSheet(palette);
                            },
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: (_only24x7 || _onlyVerified || _activeFilter != 'All')
                                    ? palette.primaryAccent.withValues(alpha: 0.15)
                                    : palette.bgPrimary.withValues(alpha: 0.7),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: (_only24x7 || _onlyVerified || _activeFilter != 'All')
                                      ? palette.primaryAccent
                                      : palette.cardBorder,
                                ),
                              ),
                              child: Center(
                                child: Icon(
                                  Icons.tune_rounded,
                                  size: 20,
                                  color: (_only24x7 || _onlyVerified || _activeFilter != 'All')
                                      ? palette.primaryAccent
                                      : palette.textTitle,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      // Recent Searches Chips (Shown when search is empty)
                      if (_searchCtrl.text.isEmpty) ...[
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          child: Row(
                            children: [
                              Text(
                                'Recent:',
                                style: GoogleFonts.urbanist(fontSize: 11, fontWeight: FontWeight.w800, color: palette.textMuted),
                              ),
                              const SizedBox(width: 6),
                              ..._recentSearches.map((term) {
                                return Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: ActionChip(
                                    label: Text(term),
                                    onPressed: () {
                                      _searchCtrl.text = term;
                                      _onSearchChanged(term);
                                    },
                                    backgroundColor: palette.bgPrimary.withValues(alpha: 0.5),
                                    side: BorderSide(color: palette.cardBorder),
                                    labelStyle: GoogleFonts.urbanist(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: palette.textTitle,
                                    ),
                                    padding: const EdgeInsets.symmetric(horizontal: 4),
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // 2. SEARCH RESULTS / SKELETON / EMPTY STATE
                Expanded(
                  child: _isLoadingResults
                      ? _buildSkeletonLoadingList(palette)
                      : filtered.isEmpty
                          ? _buildNoResultsState(palette)
                          : ListView.separated(
                              physics: const BouncingScrollPhysics(),
                              padding: const EdgeInsets.all(16),
                              itemCount: filtered.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 12),
                              itemBuilder: (ctx, idx) => _buildSanctuaryCard(filtered[idx], palette, isDark),
                            ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSkeletonLoadingList(AppThemePalette palette) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: 4,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (ctx, idx) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: palette.surfaceCard.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: palette.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(width: 38, height: 38, decoration: BoxDecoration(color: palette.cardBorder, shape: BoxShape.circle)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(width: 140, height: 14, color: palette.cardBorder),
                        const SizedBox(height: 6),
                        Container(width: 90, height: 10, color: palette.cardBorder),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(width: double.infinity, height: 12, color: palette.cardBorder),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNoResultsState(AppThemePalette palette) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: palette.primaryAccent.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.search_off_rounded, color: palette.primaryAccent, size: 32),
            ),
            const SizedBox(height: 14),
            Text(
              'No Directory Matches Found',
              style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 16, color: palette.textTitle),
            ),
            const SizedBox(height: 6),
            Text(
              'Try checking for spelling errors, clearing active filters, or searching for broader terms like "Legal", "Medical" or "TISS".',
              textAlign: TextAlign.center,
              style: GoogleFonts.urbanist(fontSize: 12.5, color: palette.textMuted, height: 1.35),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: palette.primaryAccent),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () {
                _searchCtrl.clear();
                setState(() {
                  _activeFilter = 'All';
                  _onlyVerified = false;
                  _only24x7 = false;
                });
              },
              icon: Icon(Icons.refresh_rounded, size: 16, color: palette.primaryAccent),
              label: Text('Clear All Filters', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, color: palette.primaryAccent, fontSize: 13)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSanctuaryCard(Map<String, dynamic> item, AppThemePalette palette, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [palette.cardShadow],
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: palette.primaryAccent.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    item['icon'] as String,
                    style: const TextStyle(fontSize: 20),
                  ),
                ),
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
                            item['name'] as String,
                            style: GoogleFonts.urbanist(
                              fontWeight: FontWeight.w900,
                              fontSize: 14.5,
                              color: palette.textTitle,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (item['verified'] == true) ...[
                          const SizedBox(width: 4),
                          const Icon(Icons.verified_rounded, size: 14, color: Color(0xFF2E7D32)),
                        ],
                      ],
                    ),
                    Text(
                      item['category'] as String,
                      style: GoogleFonts.urbanist(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: palette.primaryAccent,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF2E7D32).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  item['badge'] as String,
                  style: GoogleFonts.urbanist(fontSize: 10, fontWeight: FontWeight.w800, color: const Color(0xFF2E7D32)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            item['specialty'] as String,
            style: GoogleFonts.urbanist(fontSize: 12.5, fontWeight: FontWeight.w700, color: palette.textTitle, height: 1.25),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(Icons.location_on_outlined, size: 13, color: palette.textMuted),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  item['location'] as String,
                  style: GoogleFonts.urbanist(fontSize: 11, color: palette.textMuted),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 38,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: palette.primaryAccent,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () async {
                HapticFeedback.lightImpact();
                final phone = (item['contact'] as String).replaceAll(' ', '');
                final uri = Uri.parse('tel:$phone');
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri);
                }
              },
              icon: const Icon(Icons.phone_in_talk_rounded, size: 15),
              label: Text(
                'Connect Discreetly: ${item['contact']}',
                style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
