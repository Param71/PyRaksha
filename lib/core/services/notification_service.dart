import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'loved_ones_service.dart';
import 'emergency_dispatch_service.dart';

/// Notification Alert Category
enum NotificationCategory {
  sos('🚨 SOS Alert'),
  loved_one_message('💬 Loved One Message'),
  geofence('📍 Geofence'),
  peer('📡 Whisper Peer'),
  security('🔒 Security & Vault'),
  system('⚡ System & Updates');

  final String label;
  const NotificationCategory(this.label);
}

/// In-App Notification Item Model
class AppNotificationItem {
  final String id;
  final String title;
  final String message;
  final DateTime timestamp;
  final NotificationCategory category;
  final bool isRead;
  final String? deepLinkRoute; // e.g. 'map', 'vault', 'loved_ones', 'sanctuary'
  final String? senderName;
  final String? senderPhone;
  final String? channel; // 'whatsapp', 'sms', 'system'

  const AppNotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.timestamp,
    required this.category,
    this.isRead = false,
    this.deepLinkRoute,
    this.senderName,
    this.senderPhone,
    this.channel,
  });

  AppNotificationItem copyWith({
    String? id,
    String? title,
    String? message,
    DateTime? timestamp,
    NotificationCategory? category,
    bool? isRead,
    String? deepLinkRoute,
    String? senderName,
    String? senderPhone,
    String? channel,
  }) {
    return AppNotificationItem(
      id: id ?? this.id,
      title: title ?? this.title,
      message: message ?? this.message,
      timestamp: timestamp ?? this.timestamp,
      category: category ?? this.category,
      isRead: isRead ?? this.isRead,
      deepLinkRoute: deepLinkRoute ?? this.deepLinkRoute,
      senderName: senderName ?? this.senderName,
      senderPhone: senderPhone ?? this.senderPhone,
      channel: channel ?? this.channel,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'message': message,
      'timestamp': timestamp.toIso8601String(),
      'category': category.name,
      'isRead': isRead,
      'deepLinkRoute': deepLinkRoute,
      'senderName': senderName,
      'senderPhone': senderPhone,
      'channel': channel,
    };
  }

  factory AppNotificationItem.fromMap(Map<String, dynamic> map) {
    return AppNotificationItem(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      message: map['message'] ?? '',
      timestamp: DateTime.tryParse(map['timestamp'] ?? '') ?? DateTime.now(),
      category: NotificationCategory.values.firstWhere(
        (c) => c.name == map['category'],
        orElse: () => NotificationCategory.system,
      ),
      isRead: map['isRead'] ?? false,
      deepLinkRoute: map['deepLinkRoute'],
      senderName: map['senderName'],
      senderPhone: map['senderPhone'],
      channel: map['channel'],
    );
  }
}

/// Notification Service managing in-app alert feed and incoming loved ones message scanner
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  static const String _storageKey = 'pyraksha_notifications_v1';

  final ValueNotifier<List<AppNotificationItem>> notificationsNotifier =
      ValueNotifier<List<AppNotificationItem>>([]);

  List<AppNotificationItem> get notifications => notificationsNotifier.value;

  int get unreadCount => notifications.where((n) => !n.isRead).length;

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? saved = prefs.getString(_storageKey);
      if (saved != null) {
        final List<dynamic> list = jsonDecode(saved);
        final loaded = list.map((i) => AppNotificationItem.fromMap(i)).toList();
        // Sort reverse chronological
        loaded.sort((a, b) => b.timestamp.compareTo(a.timestamp));
        notificationsNotifier.value = loaded;
      } else {
        _populateDefaultNotifications();
      }
    } catch (e) {
      debugPrint('[NotificationService] Init error: $e');
      _populateDefaultNotifications();
    }
  }

  void _populateDefaultNotifications() {
    final now = DateTime.now();
    final defaults = [
      AppNotificationItem(
        id: 'notif_1',
        title: 'Home Geofence Active',
        message: 'Safe boundary beacon armed for your home perimeter.',
        timestamp: now.subtract(const Duration(minutes: 12)),
        category: NotificationCategory.geofence,
        isRead: false,
        deepLinkRoute: 'map',
      ),
      AppNotificationItem(
        id: 'notif_2',
        title: '3 Anonymous Peers Nearby',
        message: 'Discovered verified women safety nodes within 850m radius.',
        timestamp: now.subtract(const Duration(hours: 1, minutes: 20)),
        category: NotificationCategory.peer,
        isRead: false,
        deepLinkRoute: 'peer',
      ),
      AppNotificationItem(
        id: 'notif_3',
        title: 'Black Box Evidence Armed',
        message: 'AES-256 encrypted storage initialized and standing by.',
        timestamp: now.subtract(const Duration(hours: 4)),
        category: NotificationCategory.security,
        isRead: true,
        deepLinkRoute: 'vault',
      ),
    ];
    notificationsNotifier.value = defaults;
    _persist();
  }

  /// Scans an incoming phone notification / message to see if it belongs to an essential contact.
  /// If it matches an emergency contact, flags it with high priority!
  Future<AppNotificationItem?> scanIncomingNotification({
    required String sender,
    required String content,
    String channel = 'whatsapp',
  }) async {
    final lovedOnes = LovedOnesService().contacts;
    final emergencyContacts = await EmergencyDispatchService.getStoredContacts();

    // Check if sender matches any contact by name or phone
    String matchedName = sender;
    String matchedPhone = '';
    bool isEssentialContact = false;

    final cleanSender = sender.replaceAll(RegExp(r'[^0-9a-zA-Z]'), '').toLowerCase();

    for (final c in lovedOnes) {
      final cleanName = c.name.replaceAll(RegExp(r'[^0-9a-zA-Z]'), '').toLowerCase();
      final cleanPhone = c.phone.replaceAll(RegExp(r'[^0-9]'), '');

      if (cleanSender.contains(cleanName) ||
          cleanName.contains(cleanSender) ||
          (cleanPhone.isNotEmpty && cleanSender.contains(cleanPhone))) {
        matchedName = c.name;
        matchedPhone = c.phone;
        isEssentialContact = true;
        break;
      }
    }

    if (!isEssentialContact) {
      for (final ec in emergencyContacts) {
        final cleanName = ec.name.replaceAll(RegExp(r'[^0-9a-zA-Z]'), '').toLowerCase();
        final cleanPhone = ec.phone.replaceAll(RegExp(r'[^0-9]'), '');

        if (cleanSender.contains(cleanName) ||
            cleanName.contains(cleanSender) ||
            (cleanPhone.isNotEmpty && cleanSender.contains(cleanPhone))) {
          matchedName = ec.name;
          matchedPhone = ec.phone;
          isEssentialContact = true;
          break;
        }
      }
    }

    final channelTitle = channel.toLowerCase() == 'whatsapp' ? 'WhatsApp' : 'SMS';
    final notifTitle = isEssentialContact
        ? '❤️ Essential Contact • $channelTitle from $matchedName'
        : '$channelTitle Message from $matchedName';

    final item = AppNotificationItem(
      id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
      title: notifTitle,
      message: content,
      timestamp: DateTime.now(),
      category: isEssentialContact ? NotificationCategory.loved_one_message : NotificationCategory.system,
      isRead: false,
      deepLinkRoute: 'loved_ones',
      senderName: matchedName,
      senderPhone: matchedPhone,
      channel: channel,
    );

    final current = List<AppNotificationItem>.from(notifications);
    current.insert(0, item);
    notificationsNotifier.value = current;
    await _persist();
    return item;
  }

  /// Simulates an incoming message from a primary loved one for testing
  Future<AppNotificationItem> simulateLovedOneIncomingMessage({
    String? customSender,
    String? customMessage,
    String channel = 'whatsapp',
  }) async {
    final contacts = LovedOnesService().contacts;
    final sender = customSender ?? (contacts.isNotEmpty ? contacts.first.name : 'Guardian / Mom');
    final message = customMessage ?? 'Are you reaching home safely? Share live status.';

    final notif = await scanIncomingNotification(
      sender: sender,
      content: message,
      channel: channel,
    );
    return notif!;
  }

  Future<void> addNotification({
    required String title,
    required String message,
    required NotificationCategory category,
    String? deepLinkRoute,
  }) async {
    final item = AppNotificationItem(
      id: 'notif_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      message: message,
      timestamp: DateTime.now(),
      category: category,
      isRead: false,
      deepLinkRoute: deepLinkRoute,
    );

    final current = List<AppNotificationItem>.from(notifications);
    current.insert(0, item);
    notificationsNotifier.value = current;
    await _persist();
  }

  Future<void> markAsRead(String id) async {
    final current = notifications.map((n) {
      if (n.id == id) return n.copyWith(isRead: true);
      return n;
    }).toList();
    notificationsNotifier.value = current;
    await _persist();
  }

  Future<void> markAllAsRead() async {
    final current = notifications.map((n) => n.copyWith(isRead: true)).toList();
    notificationsNotifier.value = current;
    await _persist();
  }

  Future<void> removeNotification(String id) async {
    final current = notifications.where((n) => n.id != id).toList();
    notificationsNotifier.value = current;
    await _persist();
  }

  Future<void> clearAll() async {
    notificationsNotifier.value = [];
    await _persist();
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(notifications.map((n) => n.toMap()).toList());
      await prefs.setString(_storageKey, encoded);
    } catch (e) {
      debugPrint('[NotificationService] Persist error: $e');
    }
  }
}
