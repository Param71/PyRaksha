import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/whisper_pin.dart';

class AnonymousPeer {
  final String id;
  final String alias; // e.g. "Anonymous Guardian #418"
  final double distanceMeters;
  final bool isVerifiedWoman;
  final DateTime lastHeartbeat;

  const AnonymousPeer({
    required this.id,
    required this.alias,
    required this.distanceMeters,
    this.isVerifiedWoman = true,
    required this.lastHeartbeat,
  });
}

class WhisperNetworkService {
  static final WhisperNetworkService _instance = WhisperNetworkService._internal();
  factory WhisperNetworkService() => _instance;
  WhisperNetworkService._internal();

  static const String _storageKey = 'pyraksha_whisper_pins_v1';
  final ValueNotifier<List<WhisperPin>> pinsNotifier = ValueNotifier<List<WhisperPin>>([]);

  final ValueNotifier<List<AnonymousPeer>> nearbyPeersNotifier =
      ValueNotifier<List<AnonymousPeer>>([]);

  List<WhisperPin> get pins => pinsNotifier.value;
  List<AnonymousPeer> get nearbyPeers => nearbyPeersNotifier.value;

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(raw);
        pinsNotifier.value = decoded.map((item) => WhisperPin.fromJson(item)).toList();
      } else {
        pinsNotifier.value = _defaultWhisperPins();
        await _persist();
      }
    } catch (e) {
      debugPrint('[WhisperNetworkService] Init error: $e');
      pinsNotifier.value = _defaultWhisperPins();
    }

    _loadNearbyAnonymousPeers();
  }

  void _loadNearbyAnonymousPeers() {
    final now = DateTime.now();
    nearbyPeersNotifier.value = [
      AnonymousPeer(
        id: 'peer_1',
        alias: 'Anonymous Sister #209',
        distanceMeters: 280,
        lastHeartbeat: now.subtract(const Duration(seconds: 45)),
      ),
      AnonymousPeer(
        id: 'peer_2',
        alias: 'Anonymous Guardian #714',
        distanceMeters: 520,
        lastHeartbeat: now.subtract(const Duration(minutes: 2)),
      ),
      AnonymousPeer(
        id: 'peer_3',
        alias: 'Anonymous Sister #303',
        distanceMeters: 890,
        lastHeartbeat: now.subtract(const Duration(minutes: 4)),
      ),
    ];
  }

  List<WhisperPin> _defaultWhisperPins() {
    final now = DateTime.now();
    return [
      WhisperPin(
        id: 'pin_1',
        title: 'Dark Underpass • Broken Lights',
        category: 'Broken Streetlights',
        latitude: 19.2415,
        longitude: 73.1310,
        locationLabel: 'Near Main Station FOB Exit',
        upvotes: 42,
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      WhisperPin(
        id: 'pin_2',
        title: 'Safe 24/7 Pharmacy & Crowded Tea Stall',
        category: 'Safe & Busy at Night',
        latitude: 19.2390,
        longitude: 73.1290,
        locationLabel: 'Near Main Chowk',
        upvotes: 89,
        createdAt: now.subtract(const Duration(days: 3)),
      ),
      WhisperPin(
        id: 'pin_3',
        title: 'Frequent Bike Stalking / Catcalling',
        category: 'Harassment Hotspot',
        latitude: 19.2450,
        longitude: 73.1360,
        locationLabel: 'Syndicate Road near Auto Stand',
        upvotes: 27,
        createdAt: now.subtract(const Duration(days: 2)),
      ),
    ];
  }

  Future<void> addPin(WhisperPin pin) async {
    final list = List<WhisperPin>.from(pinsNotifier.value);
    list.insert(0, pin);
    pinsNotifier.value = list;
    await _persist();
  }

  Future<void> toggleUpvote(String id) async {
    final list = List<WhisperPin>.from(pinsNotifier.value);
    final idx = list.indexWhere((p) => p.id == id);
    if (idx != -1) {
      final cur = list[idx];
      final newUpvoted = !cur.isUserUpvoted;
      list[idx] = cur.copyWith(
        isUserUpvoted: newUpvoted,
        upvotes: cur.upvotes + (newUpvoted ? 1 : -1),
      );
      pinsNotifier.value = list;
      await _persist();
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = pinsNotifier.value.map((p) => p.toJson()).toList();
      await prefs.setString(_storageKey, jsonEncode(data));
    } catch (e) {
      debugPrint('[WhisperNetworkService] Persist error: $e');
    }
  }
}
