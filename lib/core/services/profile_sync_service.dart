import 'package:flutter/foundation.dart';
import '../models/user_profile.dart';
import '../models/loved_one_contact.dart';
import 'supabase_service.dart';

/// Handles all Supabase ↔ local profile synchronization.
/// All operations are offline-tolerant — failures are logged but never block the UI.
class ProfileSyncService {
  ProfileSyncService._();

  /// Upserts the full UserProfile to the Supabase `profiles` table.
  /// Uses the Supabase auth user ID as the primary key.
  static Future<void> pushProfileToCloud(UserProfile profile) async {
    try {
      final sb = SupabaseService.client;
      if (sb == null) {
        debugPrint('[ProfileSync] Supabase not connected — skipping cloud push.');
        return;
      }

      final authUser = sb.auth.currentUser;
      if (authUser == null) {
        debugPrint('[ProfileSync] No authenticated Supabase user — skipping cloud push.');
        return;
      }

      final data = _profileToSupabaseRow(profile, authUser.id);

      await sb.from('profiles').upsert(data, onConflict: 'id');
      debugPrint('[ProfileSync] Profile synced for authenticated user ${authUser.id}');

    } catch (e) {
      debugPrint('[ProfileSync] ⚠️ Cloud push failed (offline-safe): $e');
    }
  }

  /// Fetches the full profile from Supabase by the authenticated user's ID.
  /// Returns null if no cloud profile exists or Supabase is unavailable.
  static Future<UserProfile?> pullProfileFromCloud(String userId) async {
    try {
      final sb = SupabaseService.client;
      if (sb == null) {
        debugPrint('[ProfileSync] Supabase not connected — skipping cloud pull.');
        return null;
      }

      final response = await sb
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();

      if (response == null) {
        debugPrint('[ProfileSync] No cloud profile found for user $userId');
        return null;
      }

      final profile = _supabaseRowToProfile(response, userId);
      debugPrint('[ProfileSync] ✅ Profile pulled from cloud for user $userId');
      return profile;
    } catch (e) {
      debugPrint('[ProfileSync] ⚠️ Cloud pull failed (offline-safe): $e');
      return null;
    }
  }

  /// Syncs emergency contacts to the Supabase `emergency_contacts` table.
  /// Deletes existing contacts and re-inserts the current list (full replace).
  static Future<void> pushEmergencyContacts(
    String userId,
    List<LovedOneContact> contacts,
  ) async {
    try {
      final sb = SupabaseService.client;
      if (sb == null) return;

      final authUser = sb.auth.currentUser;
      if (authUser == null) return;

      // Delete existing contacts for this user
      await sb.from('emergency_contacts').delete().eq('user_id', authUser.id);

      // Insert new contacts
      if (contacts.isNotEmpty) {
        final rows = contacts.map((c) => {
          'user_id': authUser.id,
          'contact_name': c.name,
          'phone_number': c.phone,
          'relationship': c.relation,
          'is_primary': c.priority == 1,
        }).toList();

        await sb.from('emergency_contacts').insert(rows);
      }

      debugPrint('[ProfileSync] ✅ ${contacts.length} emergency contacts pushed to cloud');
    } catch (e) {
      debugPrint('[ProfileSync] ⚠️ Emergency contacts push failed: $e');
    }
  }

  /// Fetches emergency contacts from the Supabase `emergency_contacts` table.
  static Future<List<LovedOneContact>> pullEmergencyContacts(String userId) async {
    try {
      final sb = SupabaseService.client;
      if (sb == null) return [];

      final authUser = sb.auth.currentUser;
      if (authUser == null) return [];

      final response = await sb
          .from('emergency_contacts')
          .select()
          .eq('user_id', authUser.id);

      if (response.isNotEmpty) {
        final contacts = response.map<LovedOneContact>((row) {
          return LovedOneContact(
            id: row['id']?.toString() ?? 'cloud_${DateTime.now().millisecondsSinceEpoch}',
            name: row['contact_name'] ?? '',
            phone: row['phone_number'] ?? '',
            relation: row['relationship'] ?? 'Family',
            priority: (row['is_primary'] == true) ? 1 : 5,
          );
        }).toList();

        debugPrint('[ProfileSync] ✅ ${contacts.length} emergency contacts pulled from cloud');
        return contacts;
      }
    } catch (e) {
      debugPrint('[ProfileSync] ⚠️ Emergency contacts pull failed: $e');
    }
    return [];
  }

  // ── Internal Mappers ──────────────────────────────────────────────────────

  /// Converts a UserProfile into a Supabase row map.
  static Map<String, dynamic> _profileToSupabaseRow(UserProfile profile, String authId) {
    return {
      'id': authId,
      'full_name': profile.name,
      'username': profile.username,
      'email': profile.email,
      'phone_number': profile.phone.isNotEmpty ? profile.phone : null,
      'emergency_blood_group': profile.bloodGroup,
      'medical_notes': profile.medicalNotes,
      'date_of_birth': profile.dateOfBirth.isNotEmpty ? profile.dateOfBirth : null,
      'occupation_type': profile.occupationType,
      'organization': profile.organization,
      'role_or_degree': profile.roleOrDegree,
      'height': profile.height,
      'height_cm': profile.heightCm,
      'responder_notes': profile.emergencyNotes,
      'home_address': profile.homeAddress,
      'home_radius_m': profile.homeRadiusM,
      'avatar_url': profile.avatarUrl,
      'avatar_index': profile.avatarIndex,
      'bio': profile.bio,
      'website_url': profile.websiteUrl,
      'login_method': profile.loginMethod,
      'account_role': profile.accountRole,
      'is_verified_woman': profile.isVerifiedWoman,
      'verification_method': profile.verificationMethod,
      'verification_date': profile.verificationDate,
      'is_location_sharing_enabled': profile.isLocationSharingEnabled,
      'is_notification_scanner_enabled': profile.isNotificationScannerEnabled,
      'onboarding_step': profile.onboardingStep,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  /// Converts a Supabase row map back into a UserProfile.
  static UserProfile _supabaseRowToProfile(Map<String, dynamic> row, String authId) {
    final dob = (row['date_of_birth'] ?? '').toString();
    int parsedAge = 0;
    if (dob.isNotEmpty) {
      parsedAge = UserProfile.calculateAge(dob);
    }

    return UserProfile(
      id: authId,
      name: row['full_name'] ?? '',
      username: row['username'] ?? '',
      email: row['email'] ?? '',
      phone: row['phone_number'] ?? '',
      loginMethod: row['login_method'] ?? 'email',
      accountRole: row['account_role'] ?? 'user',
      onboardingStep: row['onboarding_step'] ?? 'complete',
      avatarUrl: row['avatar_url'],
      avatarIndex: row['avatar_index'] ?? 0,
      bloodGroup: row['emergency_blood_group'] ?? 'O+',
      age: parsedAge,
      dateOfBirth: dob,
      occupationType: row['occupation_type'] ?? 'student',
      organization: row['organization'] ?? '',
      roleOrDegree: row['role_or_degree'] ?? '',
      height: row['height'] ?? '',
      heightCm: row['height_cm'] ?? 0,
      // Safety PINs are never returned from Supabase. They must be verified by
      // a dedicated server-side hash flow, not stored in a client profile.
      safetyKey: '',
      emergencyNotes: row['responder_notes'] ?? '',
      medicalNotes: row['medical_notes'] ?? '',
      homeAddress: row['home_address'] ?? '',
      homeRadiusM: row['home_radius_m'] ?? 500,
      isVerifiedWoman: row['is_verified_woman'] ?? true,
      verificationMethod: row['verification_method'] ?? 'selfie_scan',
      verificationDate: row['verification_date'] ?? '',
      isLocationSharingEnabled: row['is_location_sharing_enabled'] ?? true,
      isNotificationScannerEnabled: row['is_notification_scanner_enabled'] ?? true,
      registeredAt: row['registered_at']?.toString() ?? '',
      bio: row['bio'] ?? '',
      websiteUrl: row['website_url'] ?? '',
    );
  }
}
