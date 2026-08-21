import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/calibration_settings.dart';

class CalibrationSettingsService {
  static final CalibrationSettingsService _instance = CalibrationSettingsService._internal();
  factory CalibrationSettingsService() => _instance;
  CalibrationSettingsService._internal();

  static const String _storageKey = 'pyraksha_calibration_settings_v1';
  final ValueNotifier<CalibrationSettings> settingsNotifier =
      ValueNotifier<CalibrationSettings>(const CalibrationSettings());

  CalibrationSettings get settings => settingsNotifier.value;

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        settingsNotifier.value = CalibrationSettings.fromJson(decoded);
      }
    } catch (e) {
      debugPrint('[CalibrationSettingsService] Init error: $e');
    }
  }

  Future<void> updateSettings(CalibrationSettings newSettings) async {
    settingsNotifier.value = newSettings;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, jsonEncode(newSettings.toJson()));
    } catch (e) {
      debugPrint('[CalibrationSettingsService] Persist error: $e');
    }
  }
}
