import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pyraksha_app/core/models/user_profile.dart';
import 'package:pyraksha_app/core/services/auth_service.dart';

void main() {
  test('AuthService local registry persistence', () async {
    SharedPreferences.setMockInitialValues({});
    
    // 1. Initial UserProfile creation (Signup)
    UserProfile profile = UserProfile(
      id: 'uuid123',
      name: 'Jeel',
      username: 'jeel_test',
      email: 'jeel.mashru24@sakec.ac.in',
      phone: '',
      loginMethod: 'email',
    );

    AuthService().currentUser.value = profile;
    await AuthService().updateProfile(profile);

    // Verify registry
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('pyraksha_accounts_db_v4');
    final Map<String, dynamic> accounts = jsonDecode(raw!);
    expect(accounts.containsKey('jeel_test'), true);
    expect(accounts.containsKey('jeel.mashru24@sakec.ac.in'), true);

    // 2. Update Profile with extra fields
    UserProfile updated = profile.copyWith(
      dateOfBirth: '2000-01-01',
      age: 26,
      avatarUrl: 'base64Data...',
      medicalNotes: 'Allergic to peanuts',
    );
    await AuthService().updateProfile(updated);

    // 3. Logout
    await AuthService().signOut();
    expect(AuthService().currentUser.value, null);
  });
}
