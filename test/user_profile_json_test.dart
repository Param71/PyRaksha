import 'package:flutter_test/flutter_test.dart';
import 'package:pyraksha_app/core/models/user_profile.dart';

void main() {
  test('UserProfile fromJson mapping', () {
    final original = UserProfile(
      id: 'uuid123',
      name: 'Jeel',
      username: 'jeel',
      email: 'jeel@test.com',
      phone: '1234567890',
      loginMethod: 'email',
      dateOfBirth: '2000-01-01',
      age: 26,
      avatarUrl: 'base64Data...',
      medicalNotes: 'Allergic to peanuts',
      emergencyNotes: 'Call my mom',
      organization: 'SAKEC',
      occupationType: 'student',
      roleOrDegree: 'B.Tech',
    );

    final jsonMap = original.toJson();
    final restored = UserProfile.fromJson(jsonMap);

    expect(restored.dateOfBirth, '2000-01-01');
    expect(restored.medicalNotes, 'Allergic to peanuts');
    expect(restored.emergencyNotes, 'Call my mom');
    expect(restored.organization, 'SAKEC');
    expect(restored.occupationType, 'student');
    expect(restored.roleOrDegree, 'B.Tech');
    print('All checks passed.');
  });
}
