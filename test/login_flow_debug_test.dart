import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pyraksha_app/core/models/user_profile.dart';

void main() {
  test('Simulate Login Flow', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    // 1. Initial UserProfile creation
    UserProfile profile = UserProfile(
      id: 'uuid123',
      name: 'Jeel',
      username: 'jeel',
      email: 'jeel.mashru24@sakec.ac.in',
      phone: '',
      loginMethod: 'email',
    );

    // 2. _saveAccountToRegistry
    Map<String, dynamic> accounts = {};
    String uKey = profile.username.toLowerCase();
    String eKey = profile.email.toLowerCase();

    final accData = {
      'profile': profile.toJson(),
      'password': 'Gojosatoru@9',
      'email': profile.email.toLowerCase(),
      'phone': '',
      'login_method': profile.loginMethod,
    };
    accounts[uKey] = accData;
    if (eKey.isNotEmpty) {
      accounts[eKey] = accData;
    }
    await prefs.setString('pyraksha_accounts_db_v1', jsonEncode(accounts));

    // 3. Update Profile
    UserProfile updated = profile.copyWith(
      dateOfBirth: '2000-01-01',
      age: 26,
      avatarUrl: 'base64Data...',
      medicalNotes: 'Allergic to peanuts',
    );

    // Simulate updateProfile -> _saveAccountToRegistry
    final String? raw = prefs.getString('pyraksha_accounts_db_v1');
    Map<String, dynamic> loadedAccounts = raw != null ? Map<String, dynamic>.from(jsonDecode(raw)) : {};
    
    final uKey2 = updated.username.toLowerCase();
    final eKey2 = updated.email.toLowerCase();

    final updatedAccData = {
      'profile': updated.toJson(),
      'password': 'Gojosatoru@9',
      'email': updated.email.toLowerCase(),
      'phone': '',
      'login_method': updated.loginMethod,
    };
    loadedAccounts[uKey2] = updatedAccData;
    if (eKey2.isNotEmpty) {
      loadedAccounts[eKey2] = updatedAccData;
    }
    
    try {
      await prefs.setString('pyraksha_accounts_db_v1', jsonEncode(loadedAccounts));
      print('Saved accounts DB successfully');
    } catch(e) {
      print('Failed to save accounts DB: $e');
    }

    // 4. Simulate Logout (Clear current profile)
    await prefs.remove('pyraksha_current_profile_v1');

    // 5. Simulate Login (resolveLoginIdentifier)
    const input = 'jeel.mashru24@sakec.ac.in';
    final raw2 = prefs.getString('pyraksha_accounts_db_v1');
    Map<String, dynamic> finalAccounts = raw2 != null ? Map<String, dynamic>.from(jsonDecode(raw2)) : {};
    
    bool found = false;
    for (final entry in finalAccounts.entries) {
      final acc = Map<String, dynamic>.from(entry.value);
      final accUsername = entry.key.toLowerCase();
      final accEmail = (acc['email'] ?? '').toString().toLowerCase();

      if (input == accUsername || input == accEmail) {
        found = true;
        final rawProfile = acc['profile'];
        final resolvedProfile = UserProfile.fromJson(Map<String, dynamic>.from(rawProfile));
        print('Resolved DOB: ${resolvedProfile.dateOfBirth}');
        print('Resolved Medical: ${resolvedProfile.medicalNotes}');
      }
    }
    
    if (!found) {
      print('ACCOUNT NOT FOUND!');
    }
  });
}
