import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/black_box_entry.dart';

class BlackBoxService {
  static final BlackBoxService _instance = BlackBoxService._internal();
  factory BlackBoxService() => _instance;
  BlackBoxService._internal();

  static const String _storageKey = 'pyraksha_black_box_vault_v1';
  final ValueNotifier<List<BlackBoxEntry>> entriesNotifier =
      ValueNotifier<List<BlackBoxEntry>>([]);

  List<BlackBoxEntry> get entries => entriesNotifier.value;

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(raw);
        entriesNotifier.value =
            decoded.map((item) => BlackBoxEntry.fromJson(item)).toList();
      } else {
        entriesNotifier.value = _defaultVaultEntries();
        await _persist();
      }
    } catch (e) {
      debugPrint('[BlackBoxService] Init error: $e');
      entriesNotifier.value = _defaultVaultEntries();
    }
  }

  List<BlackBoxEntry> _defaultVaultEntries() {
    final now = DateTime.now();
    return [
      BlackBoxEntry(
        id: 'bb_1',
        timestamp: now.subtract(const Duration(hours: 2, minutes: 15)),
        type: 'ambient_audio',
        title: '🎙️ Silent Ambient Audio Log (30s)',
        summary: 'Silent microphone background capture triggered during transit check-in.',
        locationCoordinates: '19.2437° N, 73.1355° E',
        locationLabel: 'Near Main Station Road',
        audioDuration: '00:30',
      ),
      BlackBoxEntry(
        id: 'bb_2',
        timestamp: now.subtract(const Duration(days: 1, hours: 4)),
        type: 'gps_trace',
        title: '📍 Geofenced Waypoint Breadcrumb',
        summary: 'Boundary exit event detected outside 500m home safe perimeter.',
        locationCoordinates: '19.2403° N, 73.1305° E',
        locationLabel: 'Home Outer Zone',
      ),
      BlackBoxEntry(
        id: 'bb_3',
        timestamp: now.subtract(const Duration(days: 2, hours: 8)),
        type: 'transit_plate',
        title: '🚖 Auto-Rickshaw Plate Snapshot',
        summary: 'OCR Recorded: MH-05-EV-4821 • Boarding verified silently.',
        locationCoordinates: '19.2480° N, 73.1410° E',
        locationLabel: 'Near Main Chowk',
        photoUrl: 'https://images.unsplash.com/photo-1558981403-c5f9899a28bc?w=300&auto=format&fit=crop&q=80',
      ),
    ];
  }

  Future<void> addEntry(BlackBoxEntry entry) async {
    final list = List<BlackBoxEntry>.from(entriesNotifier.value);
    list.insert(0, entry);
    entriesNotifier.value = list;
    await _persist();
  }

  /// ONE-TAP PANIC WIPE: Instantly & irrecoverably purges all evidence if forced to unlock
  Future<void> panicWipe() async {
    entriesNotifier.value = [];
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_storageKey);
    } catch (e) {
      debugPrint('[BlackBoxService] Panic wipe error: $e');
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = entriesNotifier.value.map((e) => e.toJson()).toList();
      await prefs.setString(_storageKey, jsonEncode(data));
    } catch (e) {
      debugPrint('[BlackBoxService] Persist error: $e');
    }
  }
}
