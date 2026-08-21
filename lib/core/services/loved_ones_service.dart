import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:home_widget/home_widget.dart';
import '../models/loved_one_contact.dart';
import 'auth_service.dart';
import 'profile_sync_service.dart';

class LovedOnesService {
  static final LovedOnesService _instance = LovedOnesService._internal();
  factory LovedOnesService() => _instance;
  LovedOnesService._internal();

  String _activeUserId = 'guest';
  final ValueNotifier<List<LovedOneContact>> lovedOnesNotifier =
      ValueNotifier<List<LovedOneContact>>([]);

  List<LovedOneContact> get contacts => lovedOnesNotifier.value;

  String _getStorageKey(String userId) => 'pyraksha_loved_ones_${userId.isNotEmpty ? userId : 'guest'}';

  Future<void> init() async {
    final currentId = AuthService().profile?.id ?? 'guest';
    await loadForUser(currentId);
  }

  Future<void> loadForUser(String userId) async {
    _activeUserId = userId.isNotEmpty ? userId : 'guest';
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_getStorageKey(_activeUserId));
      if (raw != null && raw.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(raw);
        lovedOnesNotifier.value =
            decoded.map((item) => LovedOneContact.fromJson(item)).toList();
      } else {
        // Clean state for the active account - no fake dummy contacts
        lovedOnesNotifier.value = [];
      }

      // Try pulling from cloud if not a guest
      if (_activeUserId != 'guest') {
        final cloudContacts = await ProfileSyncService.pullEmergencyContacts(_activeUserId);
        if (cloudContacts.isNotEmpty) {
          lovedOnesNotifier.value = cloudContacts;
          await _persist(syncToCloud: false); // save to local storage, don't push back
        }
      }
    } catch (e) {
      debugPrint('[LovedOnesService] Load error: $e');
      lovedOnesNotifier.value = [];
    }
  }

  Future<void> addContact(LovedOneContact contact) async {
    final list = List<LovedOneContact>.from(lovedOnesNotifier.value);
    list.add(contact);
    // Sort by priority (1 = highest)
    list.sort((a, b) => a.priority.compareTo(b.priority));
    lovedOnesNotifier.value = list;
    await _persist();
  }

  Future<void> updateContact(LovedOneContact updated) async {
    final list = List<LovedOneContact>.from(lovedOnesNotifier.value);
    final idx = list.indexWhere((c) => c.id == updated.id);
    if (idx != -1) {
      list[idx] = updated;
      list.sort((a, b) => a.priority.compareTo(b.priority));
      lovedOnesNotifier.value = list;
      await _persist();
    }
  }

  Future<void> deleteContact(String id) async {
    final list = List<LovedOneContact>.from(lovedOnesNotifier.value);
    list.removeWhere((c) => c.id == id);
    lovedOnesNotifier.value = list;
    await _persist();
  }

  Future<void> toggle15sBypass(String id) async {
    final list = List<LovedOneContact>.from(lovedOnesNotifier.value);
    final idx = list.indexWhere((c) => c.id == id);
    if (idx != -1) {
      final current = list[idx];
      list[idx] = current.copyWith(has15sBypass: !current.has15sBypass);
      lovedOnesNotifier.value = list;
      await _persist();
    }
  }

  Future<void> _persist({bool syncToCloud = true}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = lovedOnesNotifier.value.map((c) => c.toJson()).toList();
      await prefs.setString(_getStorageKey(_activeUserId), jsonEncode(data));

      if (syncToCloud && _activeUserId != 'guest') {
        // Fire and forget push to cloud
        ProfileSyncService.pushEmergencyContacts(_activeUserId, lovedOnesNotifier.value);
      }
      
      // Update Native Android Widgets
      try {
        final primaryContact = lovedOnesNotifier.value.isNotEmpty 
            ? lovedOnesNotifier.value.first.phone 
            : 'Not Set';
        
        await HomeWidget.saveWidgetData<String>('emergency_contact', primaryContact);
        await HomeWidget.updateWidget(name: 'LostPhoneWidgetReceiver', iOSName: 'LostPhoneWidget');
      } catch (e) {
        debugPrint('[LovedOnesService] Widget Update Error: $e');
      }
    } catch (e) {
      debugPrint('[LovedOnesService] Persist error: $e');
    }
  }
}
