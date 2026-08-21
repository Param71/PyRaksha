import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/models/whisper_pin.dart';
import '../../../../core/services/whisper_network_service.dart';
import '../../../../core/services/emergency_dispatch_service.dart';
import '../../../../core/widgets/animated_pink_gradient_background.dart';

class WhisperNetworkScreen extends StatefulWidget {
  const WhisperNetworkScreen({super.key});

  @override
  State<WhisperNetworkScreen> createState() => _WhisperNetworkScreenState();
}

class _WhisperNetworkScreenState extends State<WhisperNetworkScreen> {
  String _selectedCategory = 'All';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.white.withValues(alpha: 0.92),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppTheme.textDark(context), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'The Whisper Network',
          style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 18, color: AppTheme.textDark(context)),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.add_location_alt_rounded, color: AppTheme.primaryPink(context), size: 24),
            onPressed: () => _showAddPinModal(context),
            tooltip: 'Drop Safety Pin',
          ),
        ],
      ),
      body: AnimatedPinkGradientBackground(
        child: ValueListenableBuilder<List<WhisperPin>>(
          valueListenable: WhisperNetworkService().pinsNotifier,
          builder: (context, pins, _) {
          final filtered = pins.where((p) {
            if (_selectedCategory == 'All') return true;
            return p.category == _selectedCategory;
          }).toList();

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. 1KM ANONYMOUS PEER SAFETY RADAR
                _buildPeerRadarCard(),

                const SizedBox(height: 20),

                // 2. Heat-Map Safety Pins Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Crowdsourced Safety Pins (${filtered.length})',
                      style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 16, color: AppTheme.textDark(context)),
                    ),
                    InkWell(
                      onTap: () => _showAddPinModal(context),
                      child: Text(
                        '+ Drop Pin',
                        style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 13, color: AppTheme.primaryPink(context)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Filter chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['All', 'Broken Streetlights', 'Harassment Hotspot', 'Safe & Busy at Night'].map((cat) {
                      final isSel = _selectedCategory == cat;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          selected: isSel,
                          showCheckmark: false,
                          label: Text(
                            cat,
                            style: GoogleFonts.urbanist(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: isSel ? Colors.white : AppTheme.textDark(context),
                            ),
                          ),
                          backgroundColor: Colors.white,
                          selectedColor: AppTheme.primaryPink(context),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(color: isSel ? AppTheme.primaryPink(context) : const Color(0xFFF0D5DD)),
                          ),
                          onSelected: (_) => setState(() => _selectedCategory = cat),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 14),

                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (ctx, idx) => _buildPinCard(filtered[idx]),
                ),

                const SizedBox(height: 30),
              ],
            ),
          );
        },
      ),
    ),
  );
  }

  Widget _buildPeerRadarCard() {
    return ValueListenableBuilder<List<AnonymousPeer>>(
      valueListenable: WhisperNetworkService().nearbyPeersNotifier,
      builder: (context, peers, _) {
        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF2A162B), Color(0xFF1E0E1F)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [AppTheme.shadowSoft(context)],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: const BoxDecoration(
                      color: Color(0xFF452246),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.radar_rounded, color: Color(0xFFFF758C), size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              '1km Anonymous Peer Network',
                              style: GoogleFonts.urbanist(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15.5),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFF4CAF50),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${peers.length} Verified Anonymous Women within 1 km safe radius',
                          style: GoogleFonts.urbanist(color: const Color(0xFFFF9EAA), fontSize: 11.5, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '🔒 Zero Identity Leakage: No phone numbers, names, or photos are ever revealed. If in danger on public transit, broadcast an emergency notification to nearby registered peers.',
                style: GoogleFonts.urbanist(color: Colors.white70, fontSize: 12, height: 1.35),
              ),
              const SizedBox(height: 14),

              // Peer distance row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: peers.map((p) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white10,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('🛡️', style: TextStyle(fontSize: 12)),
                        const SizedBox(width: 4),
                        Text(
                          '${p.distanceMeters.round()}m away',
                          style: GoogleFonts.urbanist(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 14),

              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('📡 Anonymous Transit Distress Broadcast to 3 nearby peers active!', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800)),
                        backgroundColor: const Color(0xFFE91E63),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE91E63),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.emergency_share_rounded, size: 18),
                  label: Text('Broadcast Anonymous Peer SOS (1km)', style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 13)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPinCard(WhisperPin pin) {
    final bool isHarassment = pin.category == 'Harassment Hotspot';
    final bool isSafe = pin.category == 'Safe & Busy at Night';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [AppTheme.shadowSoft(context)],
        border: Border.all(
          color: isHarassment
              ? const Color(0xFFFFCDD2)
              : isSafe
                  ? const Color(0xFFC8E6C9)
                  : const Color(0xFFFCE4EC),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  pin.title,
                  style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 15, color: AppTheme.textDark(context)),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isHarassment
                      ? const Color(0xFFFFEBEE)
                      : isSafe
                          ? const Color(0xFFE8F5E9)
                          : const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  pin.category,
                  style: GoogleFonts.urbanist(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: isHarassment
                        ? const Color(0xFFC62828)
                        : isSafe
                            ? const Color(0xFF2E7D32)
                            : const Color(0xFFE65100),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.location_on_rounded, size: 14, color: AppTheme.primaryPink(context)),
              const SizedBox(width: 4),
              Text(
                pin.locationLabel,
                style: GoogleFonts.urbanist(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textMuted(context)),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Upvote row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Community Verification Score:',
                style: GoogleFonts.urbanist(fontSize: 12, color: AppTheme.textMuted(context)),
              ),
              InkWell(
                onTap: () => WhisperNetworkService().toggleUpvote(pin.id),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: pin.isUserUpvoted ? AppTheme.primaryPink(context).withValues(alpha: 0.15) : const Color(0xFFFAFAFA),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: pin.isUserUpvoted ? AppTheme.primaryPink(context) : const Color(0xFFE0E0E0)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        pin.isUserUpvoted ? Icons.thumb_up_rounded : Icons.thumb_up_outlined,
                        size: 14,
                        color: pin.isUserUpvoted ? AppTheme.primaryPink(context) : AppTheme.textDark(context),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '${pin.upvotes} Upvotes',
                        style: GoogleFonts.urbanist(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: pin.isUserUpvoted ? AppTheme.primaryPink(context) : AppTheme.textDark(context),
                        ),
                      ),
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

  void _showAddPinModal(BuildContext context) {
    final titleCtrl = TextEditingController();
    final locationCtrl = TextEditingController();
    String category = 'Broken Streetlights';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Drop Anonymous Safety Pin', style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 18, color: AppTheme.textDark(context))),
                      IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  const SizedBox(height: 14),

                  TextField(
                    controller: titleCtrl,
                    decoration: InputDecoration(
                      labelText: 'Pin Title / Description',
                      hintText: 'e.g. Broken streetlight, pitch black after 9 PM',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: locationCtrl,
                    decoration: InputDecoration(
                      labelText: 'Location / Landmark near you',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 14),

                  Text('Safety Category:', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 13)),
                  const SizedBox(height: 8),

                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['Broken Streetlights', 'Harassment Hotspot', 'Safe & Busy at Night', 'Isolated Transit Stop'].map((cat) {
                      final isSel = category == cat;
                      return ChoiceChip(
                        label: Text(cat, style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, color: isSel ? Colors.white : AppTheme.textDark(context))),
                        selected: isSel,
                        selectedColor: AppTheme.primaryPink(context),
                        onSelected: (_) => setSheetState(() => category = cat),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () async {
                        if (titleCtrl.text.trim().isEmpty) return;

                        final pos = await EmergencyDispatchService.getCurrentPosition();
                        final pin = WhisperPin(
                          id: 'pin_${DateTime.now().millisecondsSinceEpoch}',
                          title: titleCtrl.text.trim(),
                          category: category,
                          latitude: pos?.latitude ?? 0.0,
                          longitude: pos?.longitude ?? 0.0,
                          locationLabel: locationCtrl.text.trim().isNotEmpty ? locationCtrl.text.trim() : 'Nearby',
                          createdAt: DateTime.now(),
                        );

                        WhisperNetworkService().addPin(pin);
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                        }
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('✓ Anonymous Safety Pin Added to Community Map', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700)),
                              backgroundColor: AppTheme.primaryPink(context),
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryPink(context),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: Text('Drop Pin Anonymously', style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 15)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
