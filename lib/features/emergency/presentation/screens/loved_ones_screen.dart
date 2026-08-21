import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/models/loved_one_contact.dart';
import '../../../../core/services/loved_ones_service.dart';
import '../../../../core/services/theme_service.dart';
import '../../../../core/widgets/animated_pink_gradient_background.dart';

class LovedOnesScreen extends StatefulWidget {
  const LovedOnesScreen({super.key});

  @override
  State<LovedOnesScreen> createState() => _LovedOnesScreenState();
}

class _LovedOnesScreenState extends State<LovedOnesScreen> {
  AppThemePalette get palette => ThemeService().palette;
  String _selectedFilter = 'All';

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
              'Loved Ones • Safety Net',
              style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 18, color: palette.textTitle),
            ),
            actions: [
              IconButton(
                icon: Icon(Icons.person_add_alt_1_rounded, color: palette.primaryAccent, size: 24),
                onPressed: () {
                  HapticFeedback.lightImpact();
                  _showAddEditContactDialog(context);
                },
                tooltip: 'Add Loved One',
              ),
            ],
          ),
          body: AnimatedPinkGradientBackground(
            child: ValueListenableBuilder<List<LovedOneContact>>(
              valueListenable: LovedOnesService().lovedOnesNotifier,
              builder: (context, contacts, _) {
          final filtered = contacts.where((c) {
            if (_selectedFilter == 'Primary') return c.category == 'Primary Responder';
            if (_selectedFilter == 'Secondary') return c.category == 'Secondary Circle';
            return true;
          }).toList();

          final primaryCount = contacts.where((c) => c.category == 'Primary Responder').length;
          final bypassCount = contacts.where((c) => c.has15sBypass).length;

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Info Banner
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: palette.surfaceCard.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [palette.cardShadow],
                    border: Border.all(color: palette.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: palette.primaryAccent.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.favorite_rounded, color: palette.primaryAccent, size: 22),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Your Curated Safety Net',
                                  style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 16, color: palette.textTitle),
                                ),
                                Text(
                                  '$primaryCount Primary Responders • $bypassCount with Instant SOS Bypass',
                                  style: GoogleFonts.urbanist(fontWeight: FontWeight.w600, fontSize: 12, color: palette.primaryAccent),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'During an emergency, PyRaksha dispatches encrypted coordinates & alerts through their preferred communication channels.',
                        style: GoogleFonts.urbanist(fontSize: 12.5, color: palette.textMuted, height: 1.35),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Category Filter Chips
                Row(
                  children: ['All', 'Primary', 'Secondary'].map((filter) {
                    final isSel = _selectedFilter == filter;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        selected: isSel,
                        showCheckmark: false,
                        label: Text(
                          filter == 'All' ? 'All Contacts (${contacts.length})' : filter == 'Primary' ? 'Primary' : 'Secondary',
                          style: GoogleFonts.urbanist(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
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
                          setState(() => _selectedFilter = filter);
                        },
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 16),

                if (filtered.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Column(
                        children: [
                          const Icon(Icons.people_outline_rounded, size: 48, color: Color(0xFFD8B4BE)),
                          const SizedBox(height: 12),
                          Text(
                            'No Loved Ones in this circle yet',
                            style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 15, color: AppTheme.textDark(context)),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (ctx, idx) => _buildContactCard(filtered[idx]),
                  ),

                const SizedBox(height: 24),

                // Add Button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      _showAddEditContactDialog(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: palette.primaryAccent,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shadowColor: palette.primaryAccent.withValues(alpha: 0.3),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 22),
                    label: Text(
                      'Add Trusted Loved One',
                      style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 15),
                    ),
                  ),
                ),
                const SizedBox(height: 30),
              ],
            ),
          );
        },
      ),
    ),
  );
      },
    );
  }

  Widget _buildContactCard(LovedOneContact contact) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surfaceCard.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [palette.cardShadow],
        border: Border.all(
          color: contact.category == 'Primary Responder'
              ? palette.primaryAccent.withValues(alpha: 0.5)
              : palette.cardBorder,
          width: contact.category == 'Primary Responder' ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Avatar Emoji
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      palette.primaryAccent.withValues(alpha: 0.15),
                      palette.primaryAccent.withValues(alpha: 0.35),
                    ],
                  ),
                ),
                child: Center(
                  child: Text(
                    contact.avatarEmoji ?? '🌸',
                    style: const TextStyle(fontSize: 22),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Name & Relation
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            contact.name,
                            style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 15.5, color: palette.textTitle),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        // Online heartbeat dot
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: contact.isOnline ? const Color(0xFF4CAF50) : const Color(0xFFBDBDBD),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          '${contact.relation} • ${contact.phone}',
                          style: GoogleFonts.urbanist(fontSize: 12, fontWeight: FontWeight.w600, color: palette.textMuted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Priority Chip
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: contact.priority == 1
                      ? const Color(0xFFFFEBEE)
                      : contact.priority == 2
                          ? const Color(0xFFFFF3E0)
                          : const Color(0xFFF3E5F5),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: contact.priority == 1
                        ? const Color(0xFFFFCDD2)
                        : contact.priority == 2
                            ? const Color(0xFFFFE0B2)
                            : const Color(0xFFE1BEE7),
                  ),
                ),
                child: Text(
                  '⭐ Priority ${contact.priority}',
                  style: GoogleFonts.urbanist(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: contact.priority == 1
                        ? const Color(0xFFC62828)
                        : contact.priority == 2
                            ? const Color(0xFFE65100)
                            : const Color(0xFF6A1B9A),
                  ),
                ),
              ),
            ],
          ),

          if (contact.notes != null && contact.notes!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFFAFAFA),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '📝 ${contact.notes!}',
                style: GoogleFonts.urbanist(fontSize: 11.5, color: AppTheme.textMuted(context), fontStyle: FontStyle.italic),
              ),
            ),
          ],

          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFF5E6EB)),
          const SizedBox(height: 10),

          // Actions & Channels
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Communication Channels Trigger Buttons
              Expanded(
                child: Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    if (contact.communicationChannels.contains('whatsapp'))
                      _buildChannelAction(
                        icon: Icons.chat_rounded,
                        color: const Color(0xFF25D366),
                        label: 'WhatsApp',
                        onTap: () => _launchWhatsApp(contact.phone),
                      ),
                    if (contact.communicationChannels.contains('call'))
                      _buildChannelAction(
                        icon: Icons.call_rounded,
                        color: const Color(0xFF00B4D8),
                        label: 'Call',
                        onTap: () => _launchCall(contact.phone),
                      ),
                    if (contact.communicationChannels.contains('sms'))
                      _buildChannelAction(
                        icon: Icons.sms_rounded,
                        color: const Color(0xFFE91E63),
                        label: 'SMS',
                        onTap: () => _launchSms(contact.phone),
                      ),
                  ],
                ),
              ),

              // Edit / Delete & 15s Bypass status
              Row(
                children: [
                  // 15s Bypass Indicator & Toggle
                  GestureDetector(
                    onTap: () => LovedOnesService().toggle15sBypass(contact.id),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: contact.has15sBypass ? const Color(0xFFE8F5E9) : const Color(0xFFF5F5F5),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            contact.has15sBypass ? Icons.flash_on_rounded : Icons.timer_outlined,
                            size: 13,
                            color: contact.has15sBypass ? const Color(0xFF2E7D32) : Colors.grey,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            contact.has15sBypass ? '15s Bypass ON' : '15s Bypass OFF',
                            style: GoogleFonts.urbanist(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: contact.has15sBypass ? const Color(0xFF2E7D32) : Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: Icon(Icons.edit_outlined, size: 18, color: AppTheme.textMuted(context)),
                    onPressed: () => _showAddEditContactDialog(context, existing: contact),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Color(0xFFD32F2F)),
                    onPressed: () => _confirmDelete(contact),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChannelAction({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Text(
                label,
                style: GoogleFonts.urbanist(fontSize: 11, fontWeight: FontWeight.w800, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _launchWhatsApp(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final url = Uri.parse('https://wa.me/$cleanPhone?text=PyRaksha%20Alert:%20I%20am%20monitoring%20my%20safety.%20Live%20status%20active.');
    if (await canLaunchUrl(url)) await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  void _launchCall(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final url = Uri.parse('tel:$cleanPhone');
    if (await canLaunchUrl(url)) await launchUrl(url);
  }

  void _launchSms(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final url = Uri.parse('sms:$cleanPhone?body=PyRaksha%20Live%20Safety%20Status%20Update');
    if (await canLaunchUrl(url)) await launchUrl(url);
  }

  void _confirmDelete(LovedOneContact contact) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Remove Loved One?', style: GoogleFonts.urbanist(fontWeight: FontWeight.w900)),
        content: Text('Remove ${contact.name} from your safety network?', style: GoogleFonts.urbanist()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700)),
          ),
          ElevatedButton(
            onPressed: () {
              LovedOnesService().deleteContact(contact.id);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('✓ Removed ${contact.name}', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700)),
                  backgroundColor: AppTheme.primaryPink(context),
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD32F2F)),
            child: Text('Remove', style: GoogleFonts.urbanist(color: Colors.white, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  void _showAddEditContactDialog(BuildContext context, {LovedOneContact? existing}) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final relationCtrl = TextEditingController(text: existing?.relation ?? 'Family');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    int priority = existing?.priority ?? 1;
    String category = existing?.category ?? 'Primary Responder';
    bool hasBypass = existing?.has15sBypass ?? true;
    final List<String> channels = List<String>.from(existing?.communicationChannels ?? ['whatsapp', 'call', 'sms']);
    String emoji = existing?.avatarEmoji ?? '🌸';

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
                      Text(
                        existing == null ? 'Add Trusted Loved One' : 'Edit Loved One',
                        style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 19, color: AppTheme.textDark(context)),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Emoji picker
                  Row(
                    children: ['🌸', '💖', '🎀', '🦋', '👑', '✨'].map((e) {
                      final isSel = emoji == e;
                      return GestureDetector(
                        onTap: () => setSheetState(() => emoji = e),
                        child: Container(
                          margin: const EdgeInsets.only(right: 10),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSel ? AppTheme.primaryPink(context).withValues(alpha: 0.2) : Colors.grey.shade100,
                            border: Border.all(color: isSel ? AppTheme.primaryPink(context) : Colors.transparent, width: 2),
                          ),
                          child: Text(e, style: const TextStyle(fontSize: 20)),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),

                  // Name
                  TextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                      labelText: 'Full Name / Contact Name',
                      hintText: 'e.g. Mom, Sister, Best Friend',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Phone
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Phone Number (with Country Code)',
                      hintText: '+91 98765 43210',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Relation
                  TextField(
                    controller: relationCtrl,
                    decoration: InputDecoration(
                      labelText: 'Relationship',
                      hintText: 'Mother, Sister, Partner, Friend',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Priority (1 to 5)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Priority Level (1 = Immediate Dispatch):', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 13)),
                      Text('Level $priority', style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, color: AppTheme.primaryPink(context))),
                    ],
                  ),
                  Slider(
                    value: priority.toDouble(),
                    min: 1,
                    max: 5,
                    divisions: 4,
                    activeColor: AppTheme.primaryPink(context),
                    onChanged: (v) => setSheetState(() => priority = v.round()),
                  ),

                  // Category
                  Row(
                    children: ['Primary Responder', 'Secondary Circle'].map((cat) {
                      final isSel = category == cat;
                      return Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: ChoiceChip(
                          label: Text(cat, style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, color: isSel ? Colors.white : AppTheme.textDark(context))),
                          selected: isSel,
                          selectedColor: AppTheme.primaryPink(context),
                          onSelected: (_) => setSheetState(() => category = cat),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),

                  // 15s Bypass Switch
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('15-Second Automatic SOS Bypass', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 14)),
                    subtitle: Text('Instantly receive alert without waiting for cancellation window', style: GoogleFonts.urbanist(fontSize: 12, color: AppTheme.textMuted(context))),
                    value: hasBypass,
                    activeColor: AppTheme.primaryPink(context),
                    onChanged: (v) => setSheetState(() => hasBypass = v),
                  ),

                  // Notes
                  TextField(
                    controller: notesCtrl,
                    decoration: InputDecoration(
                      labelText: 'Special Notes (Optional)',
                      hintText: 'e.g. Has spare house keys',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Save Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {
                        if (nameCtrl.text.trim().isEmpty || phoneCtrl.text.trim().isEmpty) return;

                        final contact = LovedOneContact(
                          id: existing?.id ?? 'contact_${DateTime.now().millisecondsSinceEpoch}',
                          name: nameCtrl.text.trim(),
                          phone: phoneCtrl.text.trim(),
                          relation: relationCtrl.text.trim().isNotEmpty ? relationCtrl.text.trim() : 'Family',
                          priority: priority,
                          category: category,
                          has15sBypass: hasBypass,
                          communicationChannels: channels,
                          avatarEmoji: emoji,
                          notes: notesCtrl.text.trim().isNotEmpty ? notesCtrl.text.trim() : null,
                        );

                        if (existing == null) {
                          LovedOnesService().addContact(contact);
                        } else {
                          LovedOnesService().updateContact(contact);
                        }

                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              existing == null ? '✓ Added ${contact.name} to Safety Net' : '✓ Updated ${contact.name}',
                              style: GoogleFonts.urbanist(fontWeight: FontWeight.w700),
                            ),
                            backgroundColor: AppTheme.primaryPink(context),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryPink(context),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: Text('Save Loved One', style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 15)),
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
