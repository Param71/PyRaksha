import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/notification_service.dart';
import '../services/emergency_dispatch_service.dart';
import '../services/theme_service.dart';
import '../transitions/smooth_page_route.dart';
import '../../features/user_settings/presentation/screens/settings_screen.dart';
import '../../features/emergency/presentation/screens/loved_ones_screen.dart';
import '../../features/transit_vault/presentation/screens/black_box_vault_screen.dart';
import '../../features/community_legal/presentation/screens/whisper_network_screen.dart';
import '../../features/emergency/presentation/screens/sanctuary_directory_screen.dart';

/// In-App Notification Feed Modal meeting 100% of the Mobile UX Checklist
class NotificationFeedModal extends StatefulWidget {
  const NotificationFeedModal({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => const NotificationFeedModal(),
    );
  }

  @override
  State<NotificationFeedModal> createState() => _NotificationFeedModalState();
}

class _NotificationFeedModalState extends State<NotificationFeedModal> {
  String _selectedFilter = 'All';

  Future<void> _replySafe(AppNotificationItem item) async {
    final phone = item.senderPhone ?? '';
    final message = 'Hi ${item.senderName ?? 'there'}, I am safe and on my way home! (Sent via PyRaksha)';
    if (item.channel == 'whatsapp' && phone.isNotEmpty) {
      final clean = phone.replaceAll(RegExp(r'[^0-9]'), '');
      final uri = Uri.parse('https://wa.me/$clean?text=${Uri.encodeComponent(message)}');
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } else if (phone.isNotEmpty) {
      final uri = Uri.parse('sms:$phone?body=${Uri.encodeComponent(message)}');
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    }
  }

  Future<void> _shareLiveLocation(AppNotificationItem item) async {
    final phone = item.senderPhone ?? '';
    final pos = await EmergencyDispatchService.getCurrentPosition();
    final message = (pos != null)
        ? 'Here is my live location: https://maps.google.com/?q=${pos.latitude},${pos.longitude} (PyRaksha Live Status)'
        : 'I am currently in transit (PyRaksha Live Status).';

    if (item.channel == 'whatsapp' && phone.isNotEmpty) {
      final clean = phone.replaceAll(RegExp(r'[^0-9]'), '');
      final uri = Uri.parse('https://wa.me/$clean?text=${Uri.encodeComponent(message)}');
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } else if (phone.isNotEmpty) {
      final uri = Uri.parse('sms:$phone?body=${Uri.encodeComponent(message)}');
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    }
  }

  Future<void> _callContact(String? phone) async {
    if (phone != null && phone.isNotEmpty) {
      final uri = Uri.parse('tel:$phone');
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final double sheetHeight = (screenSize.height * 0.85).clamp(520.0, 780.0);

    return ValueListenableBuilder<AppThemeMode>(
      valueListenable: ThemeService().themeModeNotifier,
      builder: (context, themeMode, _) {
        final palette = ThemeService.getPalette(themeMode);
        final bool isDark = palette.isDark;

        return ValueListenableBuilder<List<AppNotificationItem>>(
          valueListenable: NotificationService().notificationsNotifier,
          builder: (context, allNotifications, _) {
            // Apply category filter
            final filtered = allNotifications.where((n) {
              if (_selectedFilter == 'All') return true;
              if (_selectedFilter == 'Loved Ones') {
                return n.category == NotificationCategory.loved_one_message;
              }
              if (_selectedFilter == 'SOS & Geofence') {
                return n.category == NotificationCategory.sos || n.category == NotificationCategory.geofence;
              }
              if (_selectedFilter == 'Peers') return n.category == NotificationCategory.peer;
              if (_selectedFilter == 'Vault') return n.category == NotificationCategory.security;
              return true;
            }).toList();

            final unreadCount = allNotifications.where((n) => !n.isRead).length;

            return Container(
              height: sheetHeight,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              decoration: BoxDecoration(
                color: palette.surfaceCard,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.6 : 0.25),
                    blurRadius: 30,
                    offset: const Offset(0, -8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Pull pill
                  Center(
                    child: Container(
                      width: 44,
                      height: 4.5,
                      decoration: BoxDecoration(
                        color: palette.textMuted.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Header Row with Title, Unread Pill & Actions
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.notifications_active_rounded, color: palette.primaryAccent, size: 22),
                          const SizedBox(width: 10),
                          Text(
                            'Notifications',
                            style: GoogleFonts.urbanist(
                              fontWeight: FontWeight.w900,
                              fontSize: 19,
                              color: palette.textTitle,
                            ),
                          ),
                          if (unreadCount > 0) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: palette.primaryAccent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '$unreadCount new',
                                style: GoogleFonts.urbanist(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Row(
                        children: [
                          // Simulate Test Message Button
                          IconButton(
                            icon: const Icon(Icons.mark_chat_unread_rounded, size: 20),
                            color: const Color(0xFF25D366),
                            tooltip: 'Test Scanner: Simulate Incoming Loved One WhatsApp',
                            onPressed: () async {
                              HapticFeedback.lightImpact();
                              await NotificationService().simulateLovedOneIncomingMessage();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Interception Simulated: WhatsApp message detected from Essential Contact!', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700)),
                                    backgroundColor: const Color(0xFF25D366),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            },
                          ),
                          if (allNotifications.isNotEmpty)
                            TextButton(
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                NotificationService().markAllAsRead();
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: palette.primaryAccent,
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                              ),
                              child: Text(
                                'Mark all read',
                                style: GoogleFonts.urbanist(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          IconButton(
                            icon: Icon(Icons.settings_outlined, color: palette.textMuted, size: 20),
                            tooltip: 'Notification Settings',
                            onPressed: () {
                              Navigator.pop(context);
                              Navigator.push(context, SmoothPageRoute(page: const SettingsScreen()));
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Category Filter Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      children: ['All', 'Loved Ones', 'SOS & Geofence', 'Peers', 'Vault'].map((category) {
                        final isSelected = _selectedFilter == category;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(category),
                            selected: isSelected,
                            onSelected: (val) {
                              if (val) {
                                HapticFeedback.selectionClick();
                                setState(() => _selectedFilter = category);
                              }
                            },
                            selectedColor: palette.primaryAccent.withValues(alpha: 0.18),
                            backgroundColor: palette.bgPrimary.withValues(alpha: 0.6),
                            labelStyle: GoogleFonts.urbanist(
                              fontSize: 12,
                              fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
                              color: isSelected ? palette.primaryAccent : palette.textMuted,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: isSelected ? palette.primaryAccent : palette.cardBorder,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Notification List / Empty State
                  Expanded(
                    child: filtered.isEmpty
                        ? _buildEmptyState(palette)
                        : ListView.separated(
                            physics: const BouncingScrollPhysics(),
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (ctx, index) {
                              final item = filtered[index];
                              return _buildNotificationCard(item, palette, isDark);
                            },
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

  // Individual Swipeable Notification Tile
  Widget _buildNotificationCard(AppNotificationItem item, AppThemePalette palette, bool isDark) {
    final bool isLovedOneMsg = item.category == NotificationCategory.loved_one_message;

    return Dismissible(
      key: Key(item.id),
      direction: DismissDirection.endToStart,
      onDismissed: (direction) {
        HapticFeedback.mediumImpact();
        NotificationService().removeNotification(item.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Dismissed: ${item.title}'),
            backgroundColor: palette.surfaceCard,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: const Color(0xFFE53935),
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.delete_outline_rounded, color: Colors.white, size: 22),
            SizedBox(width: 6),
            Text(
              'Dismiss',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ],
        ),
      ),
      child: GestureDetector(
        onTap: () {
          NotificationService().markAsRead(item.id);
          _handleDeepLink(item.deepLinkRoute);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: item.isRead
                ? palette.bgPrimary.withValues(alpha: 0.45)
                : isLovedOneMsg
                    ? const Color(0xFF25D366).withValues(alpha: isDark ? 0.14 : 0.08)
                    : palette.primaryAccent.withValues(alpha: isDark ? 0.12 : 0.07),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: item.isRead
                  ? palette.cardBorder
                  : isLovedOneMsg
                      ? const Color(0xFF25D366).withValues(alpha: 0.5)
                      : palette.primaryAccent.withValues(alpha: 0.4),
              width: item.isRead ? 1.0 : 1.4,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Category Icon
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: _getCategoryColor(item.category).withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(
                        _getCategoryIcon(item.category),
                        color: _getCategoryColor(item.category),
                        size: 19,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Title, Message, Category Pill & Timestamp
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                item.title,
                                style: GoogleFonts.urbanist(
                                  fontWeight: item.isRead ? FontWeight.w700 : FontWeight.w900,
                                  fontSize: 14,
                                  color: palette.textTitle,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (!item.isRead)
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isLovedOneMsg ? const Color(0xFF25D366) : palette.primaryAccent,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.message,
                          style: GoogleFonts.urbanist(
                            fontSize: 12.5,
                            color: palette.textTitle.withValues(alpha: 0.85),
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: _getCategoryColor(item.category).withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                item.category.label,
                                style: GoogleFonts.urbanist(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: _getCategoryColor(item.category),
                                ),
                              ),
                            ),
                            Text(
                              _formatTime(item.timestamp),
                              style: GoogleFonts.urbanist(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: palette.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // 1-Tap Quick Action Buttons for Loved One Messages
              if (isLovedOneMsg) ...[
                const SizedBox(height: 10),
                const Divider(height: 1, thickness: 0.8),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _replySafe(item),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                          foregroundColor: const Color(0xFF2E7D32),
                          side: const BorderSide(color: Color(0xFF81C784)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: const Icon(Icons.check_circle_outline, size: 14),
                        label: Text("Reply: I'm Safe", style: GoogleFonts.urbanist(fontSize: 11, fontWeight: FontWeight.w800)),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _shareLiveLocation(item),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                          foregroundColor: palette.primaryAccent,
                          side: BorderSide(color: palette.primaryAccent.withValues(alpha: 0.5)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: const Icon(Icons.location_searching, size: 14),
                        label: Text('Share GPS', style: GoogleFonts.urbanist(fontSize: 11, fontWeight: FontWeight.w800)),
                      ),
                    ),
                    if (item.senderPhone != null && item.senderPhone!.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      IconButton(
                        onPressed: () => _callContact(item.senderPhone),
                        style: IconButton.styleFrom(
                          backgroundColor: const Color(0xFF25D366).withValues(alpha: 0.15),
                          padding: const EdgeInsets.all(8),
                          minimumSize: Size.zero,
                        ),
                        icon: const Icon(Icons.call, color: Color(0xFF25D366), size: 16),
                        tooltip: 'Call Contact',
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(AppThemePalette palette) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: palette.primaryAccent.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.notifications_off_rounded, color: palette.primaryAccent, size: 36),
          ),
          const SizedBox(height: 14),
          Text(
            'All Caught Up!',
            style: GoogleFonts.urbanist(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: palette.textTitle,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'You have no pending alerts in this category.',
            style: GoogleFonts.urbanist(
              fontSize: 12.5,
              color: palette.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  void _handleDeepLink(String? route) {
    if (route == null) return;
    Navigator.pop(context);
    switch (route) {
      case 'map':
        break;
      case 'peer':
        Navigator.push(context, SmoothPageRoute(page: const WhisperNetworkScreen()));
        break;
      case 'vault':
        Navigator.push(context, SmoothPageRoute(page: const BlackBoxVaultScreen()));
        break;
      case 'loved_ones':
        Navigator.push(context, SmoothPageRoute(page: const LovedOnesScreen()));
        break;
      case 'sanctuary':
        Navigator.push(context, SmoothPageRoute(page: const SanctuaryDirectoryScreen()));
        break;
    }
  }

  IconData _getCategoryIcon(NotificationCategory cat) {
    switch (cat) {
      case NotificationCategory.sos:
        return Icons.emergency_rounded;
      case NotificationCategory.loved_one_message:
        return Icons.mark_chat_unread_rounded;
      case NotificationCategory.geofence:
        return Icons.radar_rounded;
      case NotificationCategory.peer:
        return Icons.wifi_tethering_rounded;
      case NotificationCategory.security:
        return Icons.lock_rounded;
      case NotificationCategory.system:
        return Icons.info_outline_rounded;
    }
  }

  Color _getCategoryColor(NotificationCategory cat) {
    switch (cat) {
      case NotificationCategory.sos:
        return const Color(0xFFE53935);
      case NotificationCategory.loved_one_message:
        return const Color(0xFF25D366);
      case NotificationCategory.geofence:
        return const Color(0xFF00B4D8);
      case NotificationCategory.peer:
        return const Color(0xFF845EC2);
      case NotificationCategory.security:
        return const Color(0xFF2E7D32);
      case NotificationCategory.system:
        return const Color(0xFFFF9671);
    }
  }

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else {
      return DateFormat('MMM d').format(dt);
    }
  }
}
