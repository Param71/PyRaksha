import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:home_widget/home_widget.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';
import '../models/user_profile.dart';
import 'loved_ones_service.dart';
import 'profile_sync_service.dart';
import 'supabase_service.dart';

class PasswordValidationResult {
  final bool hasMinLength;
  final bool hasUppercase;
  final bool hasLowercase;
  final bool hasNumber;
  final bool hasSymbol;

  const PasswordValidationResult({
    required this.hasMinLength,
    required this.hasUppercase,
    required this.hasLowercase,
    required this.hasNumber,
    required this.hasSymbol,
  });

  bool get isValid => hasMinLength && hasUppercase && hasLowercase && hasNumber && hasSymbol;

  String? get errorMessage {
    if (isValid) return null;
    final missing = <String>[];
    if (!hasMinLength) missing.add('at least 8 characters');
    if (!hasUppercase) missing.add('one uppercase letter');
    if (!hasLowercase) missing.add('one lowercase letter');
    if (!hasNumber) missing.add('one number');
    if (!hasSymbol) missing.add('one symbol');
    return 'Password must contain ${missing.join(', ')}.';
  }
}

/// Supabase is PyRaksha's only authentication authority. Do not add a
/// device-local password, account list, or offline sign-in path.
class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final ValueNotifier<UserProfile?> currentUser = ValueNotifier<UserProfile?>(null);
  final ValueNotifier<bool> isAuthenticated = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isInitialized = ValueNotifier<bool>(false);
  StreamSubscription<AuthState>? _authSubscription;
  UserProfile? _pendingRegistrationProfile;
  String? lastError;
  bool emailConfirmationPending = false;

  UserProfile? get profile => currentUser.value;
  UserProfile? get pendingProfile => _pendingRegistrationProfile;
  // Legacy OTP screens remain temporarily compilable but phone auth is disabled.
  String get pendingOtpCode => '';

  static PasswordValidationResult validatePassword(String password) => PasswordValidationResult(
        hasMinLength: password.length >= 8,
        hasUppercase: RegExp(r'[A-Z]').hasMatch(password),
        hasLowercase: RegExp(r'[a-z]').hasMatch(password),
        hasNumber: RegExp(r'[0-9]').hasMatch(password),
        hasSymbol: RegExp(r'[!@#\$%^&*(),.?":{}|<>\-_+=\[\]\\/~`]').hasMatch(password),
      );

  Future<void> init() async {
    if (isInitialized.value) return;
    final sb = SupabaseService.client;
    if (sb == null) {
      lastError = 'Authentication is not configured for this build.';
      isInitialized.value = true;
      return;
    }
    _authSubscription ??= sb.auth.onAuthStateChange.listen((state) async {
      final session = state.session;
      if (session == null || session.isExpired) {
        await _setSignedOut();
      } else {
        await _hydrateAuthenticatedUser(session.user);
      }
    });
    final session = sb.auth.currentSession;
    if (session != null && !session.isExpired) {
      await _hydrateAuthenticatedUser(session.user);
    } else {
      await _setSignedOut();
    }
    isInitialized.value = true;
  }

  Future<void> _hydrateAuthenticatedUser(User authUser) async {
    try {
      var cloudProfile = await ProfileSyncService.pullProfileFromCloud(authUser.id);
      if (cloudProfile == null) {
        // The database trigger normally creates this row. This fallback never
        // invents a client-side account identity.
        final seed = UserProfile(
          id: authUser.id,
          name: (authUser.userMetadata?['full_name'] ?? authUser.userMetadata?['name'] ?? authUser.email?.split('@').first ?? 'PyRaksha user').toString(),
          username: (authUser.userMetadata?['username'] ?? authUser.email?.split('@').first ?? '').toString().toLowerCase(),
          email: authUser.email ?? '',
          phone: authUser.phone ?? '',
          loginMethod: authUser.appMetadata['provider']?.toString() == 'google' ? 'google' : 'email',
          accountRole: authUser.userMetadata?['account_role']?.toString() ?? 'user',
          avatarUrl: authUser.userMetadata?['avatar_url']?.toString() ?? authUser.userMetadata?['picture']?.toString(),
          isVerifiedWoman: false,
          verificationMethod: 'pending',
        );
        await ProfileSyncService.pushProfileToCloud(seed);
        cloudProfile = await ProfileSyncService.pullProfileFromCloud(authUser.id);
      }
      if (cloudProfile != null) {
        // Fallback: If the database trigger failed to save the role, enforce it from the auth session.
        final metadataRole = authUser.userMetadata?['account_role']?.toString();
        if (metadataRole != null && metadataRole != cloudProfile.accountRole) {
          cloudProfile = cloudProfile.copyWith(accountRole: metadataRole);
          // Try to sync it back to the database gracefully, but don't crash if RLS blocks it.
          try {
            await ProfileSyncService.pushProfileToCloud(cloudProfile);
          } catch (_) {}
        }
      }
      
      currentUser.value = cloudProfile;
      isAuthenticated.value = cloudProfile != null;
      if (cloudProfile != null) await LovedOnesService().loadForUser(cloudProfile.id);
    } catch (error) {
      lastError = 'Could not load your secure profile.';
      debugPrint('[AuthService] profile hydration failed: $error');
      await _setSignedOut();
    }
  }

  Future<void> _setSignedOut() async {
    currentUser.value = null;
    isAuthenticated.value = false;
    _pendingRegistrationProfile = null;
    await LovedOnesService().loadForUser('guest');
  }

  Future<bool> checkUsernameAvailable(String username) async {
    final candidate = username.trim().toLowerCase().replaceAll(' ', '_');
    if (!RegExp(r'^[a-z0-9_]{3,30}$').hasMatch(candidate)) return false;
    
    final client = SupabaseService.client;
    if (client == null) throw Exception('Backend disconnected');
    
    try {
      final value = await client.rpc('is_username_available', params: {'candidate': candidate});
      return value == true;
    } catch (e) {
      throw Exception('Server error'); 
    }
  }

  Future<bool> checkEmailAvailable(String email) async {
    final candidate = email.trim().toLowerCase();
    if (!candidate.contains('@')) return false;
    
    final client = SupabaseService.client;
    if (client == null) throw Exception('Backend disconnected');
    
    try {
      final value = await client.rpc('is_email_available', params: {'candidate': candidate});
      return value == true;
    } catch (e) {
      throw Exception('Server error');
    }
  }

  Future<bool> signUpWithEmail({
    required String name,
    required String username,
    required String email,
    required String phone,
    required String password,
    String accountRole = 'user',
  }) async {
    lastError = null;
    emailConfirmationPending = false;
    final validation = validatePassword(password);
    final sb = SupabaseService.client;
    final cleanEmail = email.trim().toLowerCase();
    final cleanUsername = username.trim().toLowerCase().replaceAll(' ', '_');
    if (!validation.isValid) {
      lastError = validation.errorMessage;
      return false;
    }
    if (sb == null || name.trim().isEmpty || !cleanEmail.contains('@') || !RegExp(r'^[a-z0-9_]{3,30}$').hasMatch(cleanUsername)) {
      lastError = sb == null ? 'Authentication is not configured for this build.' : 'Enter a valid name, email address, and username.';
      return false;
    }
    
    try {
      final isEmailAvailable = await checkEmailAvailable(cleanEmail);
      if (!isEmailAvailable) {
        lastError = 'This email is already registered. Please sign in instead.';
        return false;
      }
    } catch (_) {
      lastError = 'Could not verify email availability. Please check your connection.';
      return false;
    }
    
    try {
      final response = await sb.auth.signUp(
        email: cleanEmail,
        password: password,
        emailRedirectTo: AppConfig.authRedirectUrl.isEmpty ? null : AppConfig.authRedirectUrl,
        data: {'full_name': name.trim(), 'username': cleanUsername, 'account_role': accountRole},
      );
      if (response.user == null) {
        lastError = 'We could not start account setup. Please try again.';
        return false;
      }
      // Confirm-email projects intentionally obscure whether an email already
      // belongs to an account. Do not create a local account or claim success.
      emailConfirmationPending = response.session == null;
      if (response.session != null) await _hydrateAuthenticatedUser(response.session!.user);
      return true;
    } on AuthException catch (error) {
      lastError = error.message;
      return false;
    } catch (_) {
      lastError = 'Could not connect to secure sign-up. Please retry.';
      return false;
    }
  }

  Future<bool> signInWithPassword({required String usernameOrEmail, required String password}) async {
    lastError = null;
    final email = usernameOrEmail.trim().toLowerCase();
    final sb = SupabaseService.client;
    if (sb == null || !email.contains('@') || password.isEmpty) {
      lastError = sb == null ? 'Authentication is not configured for this build.' : 'Enter your email address and password.';
      return false;
    }
    try {
      final response = await sb.auth.signInWithPassword(email: email, password: password);
      if (response.user == null || response.session == null) return false;
      await _hydrateAuthenticatedUser(response.user!);
      return isAuthenticated.value;
    } on AuthException {
      lastError = 'Invalid email or password.';
      return false;
    } catch (_) {
      lastError = 'Could not connect to secure sign-in. Please retry.';
      return false;
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    final sb = SupabaseService.client;
    if (sb == null || !email.trim().contains('@')) return false;
    try {
      await sb.auth.resetPasswordForEmail(
        email.trim().toLowerCase(),
        redirectTo: AppConfig.authRedirectUrl.isEmpty ? null : AppConfig.authRedirectUrl,
      );
    } catch (_) {
      // Keep UI feedback generic to prevent account enumeration.
    }
    return true;
  }

  Future<bool> signInWithGoogle() async {
    lastError = null;
    final sb = SupabaseService.client;
    if (sb == null) return false;
    if (kIsWeb) {
      try {
        return await sb.auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: AppConfig.authRedirectUrl.isEmpty ? null : AppConfig.authRedirectUrl,
        );
      } catch (_) {
        lastError = 'Could not start Google sign-in.';
        return false;
      }
    }
    if (AppConfig.googleWebClientId.isEmpty) {
      lastError = 'Google sign-in is not configured for this build.';
      return false;
    }
    try {
      final selected = await GoogleSignIn(serverClientId: AppConfig.googleWebClientId).signIn();
      if (selected == null) return false;
      final tokens = await selected.authentication;
      if (tokens.idToken == null) return false;
      final response = await sb.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: tokens.idToken!,
        accessToken: tokens.accessToken,
      );
      if (response.user == null) return false;
      await _hydrateAuthenticatedUser(response.user!);
      return isAuthenticated.value;
    } catch (_) {
      lastError = 'Google sign-in failed. Please try again.';
      return false;
    }
  }

  Future<void> updateProfile(UserProfile updated) async {
    final authUser = SupabaseService.client?.auth.currentUser;
    if (authUser == null || authUser.id != updated.id) throw StateError('No matching authenticated user session.');
    await ProfileSyncService.pushProfileToCloud(updated);
    currentUser.value = updated;
    try {
      await HomeWidget.saveWidgetData<String>('owner_name', updated.name);
      await HomeWidget.updateWidget(name: 'LostPhoneWidgetReceiver', iOSName: 'LostPhoneWidget');
    } catch (_) {}
  }

  Future<Map<String, dynamic>> changePassword({required String currentPassword, required String newPassword}) async {
    final activeUser = currentUser.value;
    final sb = SupabaseService.client;
    final validation = validatePassword(newPassword);
    if (!validation.isValid) return {'success': false, 'message': validation.errorMessage};
    if (activeUser == null || sb == null || activeUser.email.isEmpty) {
      return {'success': false, 'message': 'Use account recovery to set a password.'};
    }
    try {
      await sb.auth.signInWithPassword(email: activeUser.email, password: currentPassword);
      await sb.auth.updateUser(UserAttributes(password: newPassword));
      return {'success': true, 'message': 'Password changed successfully.'};
    } on AuthException {
      return {'success': false, 'message': 'Current password does not match.'};
    } catch (_) {
      return {'success': false, 'message': 'Password could not be changed.'};
    }
  }

  Future<bool> changeSafetyKeyPin(String newPin) async => RegExp(r'^\d{4}$').hasMatch(newPin);
  Future<List<UserProfile>> getAllRegisteredAccounts() async => currentUser.value == null ? [] : [currentUser.value!];

  Future<void> signOut() async {
    try {
      await SupabaseService.client?.auth.signOut();
    } finally {
      await _setSignedOut();
    }
  }

  Future<bool> deleteAccount({required String confirmationKey}) async {
    final activeUser = currentUser.value;
    final sb = SupabaseService.client;
    
    if (activeUser == null || sb == null) {
      lastError = 'Not authenticated or disconnected.';
      return false;
    }
    
    // Safety check for user intention
    if (confirmationKey.toLowerCase() != activeUser.username.toLowerCase()) {
      lastError = 'Username does not match. Try again.';
      return false;
    }

    try {
      await sb.rpc('delete_user_account');
      await signOut();
      return true;
    } catch (e) {
      debugPrint('[AuthService] Delete account error: $e');
      lastError = 'Could not delete your account.';
      return false;
    }
  }

  // Disabled legacy phone/onboarding APIs. They preserve build compatibility
  // until obsolete screens are removed from navigation.
  Future<bool> signUpWithPhone({required String name, required String username, required String phone, String accountRole = 'user'}) async => false;
  Future<bool> verifyPhoneOtp(String enteredOtp) async => false;
  Future<bool> verify2FA({required String enteredOtp, required String enteredSafetyKey}) async => false;
  Future<bool> sendLoginOtpForPhone(String phoneOrUsername) async => false;
  void updateBiometricVerification({required bool isVerifiedWoman, String? capturedPhotoUrl}) {}
  void updateAvatar(int avatarIndex, String? avatarUrl) {}
  void updateVicinity(String address, int radiusM) {}
  Future<void> finalizeOnboarding(UserProfile profile) => updateProfile(profile);
}
