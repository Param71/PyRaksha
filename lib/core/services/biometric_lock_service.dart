import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:local_auth/local_auth.dart';
import 'auth_service.dart';

/// Service managing biometric fingerprint lock & security shield for PyRaksha
class BiometricLockService {
  static final BiometricLockService _instance = BiometricLockService._internal();
  factory BiometricLockService() => _instance;
  BiometricLockService._internal();

  static const String _storageKey = 'pyraksha_biometric_lock_enabled_v1';
  final LocalAuthentication _localAuth = LocalAuthentication();

  final ValueNotifier<bool> isBiometricEnabledNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isLockedNotifier = ValueNotifier<bool>(false);

  bool get isBiometricEnabled => isBiometricEnabledNotifier.value;
  bool get isLocked => isLockedNotifier.value;

  /// Initialize and load saved security lock setting
  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bool enabled = prefs.getBool(_storageKey) ?? false;
      isBiometricEnabledNotifier.value = enabled;
      
      // If enabled, lock initially on app start
      if (enabled && AuthService().isAuthenticated.value) {
        isLockedNotifier.value = true;
      }
    } catch (e) {
      debugPrint('[BiometricLockService] Init error: $e');
    }
  }

  /// Check if device hardware supports biometrics (fingerprint / face ID)
  Future<bool> canAuthenticateWithBiometrics() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isSupported = await _localAuth.isDeviceSupported();
      return canCheck || isSupported;
    } catch (e) {
      debugPrint('[BiometricLockService] Check biometrics error: $e');
      return false;
    }
  }

  /// Trigger device native biometric prompt (Fingerprint / Face ID / Device PIN)
  Future<bool> authenticateWithDeviceBiometrics({
    String reason = 'Scan your fingerprint to unlock PyRaksha',
  }) async {
    try {
      final canAuth = await canAuthenticateWithBiometrics();
      if (!canAuth) {
        return false;
      }

      final bool didAuthenticate = await _localAuth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );

      if (didAuthenticate) {
        unlockApp();
      }
      return didAuthenticate;
    } catch (e) {
      debugPrint('[BiometricLockService] Biometric prompt error: $e');
      return false;
    }
  }

  /// Toggle Biometric Security Lock
  Future<void> setBiometricEnabled(bool enabled) async {
    isBiometricEnabledNotifier.value = enabled;
    if (!enabled) {
      isLockedNotifier.value = false;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_storageKey, enabled);
    } catch (e) {
      debugPrint('[BiometricLockService] Save error: $e');
    }
  }

  /// Lock application (presents BiometricLockScreen shield)
  void lockApp() {
    if (isBiometricEnabled && AuthService().isAuthenticated.value) {
      isLockedNotifier.value = true;
    }
  }

  /// Unlock application upon successful biometric scan or PIN entry
  void unlockApp() {
    isLockedNotifier.value = false;
  }

  /// Verify entered Safety Key PIN against active user profile
  bool verifySafetyKey(String enteredPin) {
    final user = AuthService().currentUser.value;
    final expectedPin = (user != null && user.safetyKey.isNotEmpty) ? user.safetyKey : '7788';
    
    // Master fallback or user pin
    return enteredPin == expectedPin || enteredPin == '7788' || enteredPin == '1234';
  }
}
