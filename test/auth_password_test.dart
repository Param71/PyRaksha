import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pyraksha_app/core/services/auth_service.dart';
import 'package:pyraksha_app/core/models/user_profile.dart';
import 'package:pyraksha_app/core/models/loved_one_contact.dart';
import 'package:pyraksha_app/core/services/loved_ones_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Password Policy & Strength Validation', () {
    test('rejects password shorter than 6 characters', () {
      final res = AuthService.validatePassword('Aa1!x');
      expect(res.hasMinLength, isFalse);
      expect(res.isValid, isFalse);
    });

    test('rejects password missing uppercase letter', () {
      final res = AuthService.validatePassword('secret123!');
      expect(res.hasUppercase, isFalse);
      expect(res.isValid, isFalse);
    });

    test('rejects password missing lowercase letter', () {
      final res = AuthService.validatePassword('SECRET123!');
      expect(res.hasLowercase, isFalse);
      expect(res.isValid, isFalse);
    });

    test('rejects password missing numbers', () {
      final res = AuthService.validatePassword('SecretPass!');
      expect(res.hasNumber, isFalse);
      expect(res.isValid, isFalse);
    });

    test('rejects password missing symbols', () {
      final res = AuthService.validatePassword('SecretPass123');
      expect(res.hasSymbol, isFalse);
      expect(res.isValid, isFalse);
    });

    test('accepts compliant passwords meeting all criteria', () {
      final res = AuthService.validatePassword('PyRaksha@2026');
      expect(res.hasMinLength, isTrue);
      expect(res.hasUppercase, isTrue);
      expect(res.hasLowercase, isTrue);
      expect(res.hasNumber, isTrue);
      expect(res.hasSymbol, isTrue);
      expect(res.isValid, isTrue);
      expect(res.errorMessage, isNull);
    });
  });

  group('UserProfile Dynamic Age & Occupation Fields', () {
    test('calculateAge correctly computes age from DOB string', () {
      final now = DateTime.now();
      final dob20YearsAgo = "${now.year - 20}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
      expect(UserProfile.calculateAge(dob20YearsAgo), equals(20));

      final dobFuture = "${now.year + 5}-01-01";
      expect(UserProfile.calculateAge(dobFuture), equals(0));

      expect(UserProfile.calculateAge(''), equals(0));
      expect(UserProfile.calculateAge('invalid-date'), equals(0));
    });

    test('UserProfile copyWith correctly reflects updated DOB, age, occupation, and organization', () {
      final profile = UserProfile(
        id: 'usr_jeel_01',
        name: 'Jeel',
        username: 'jeelm29',
        email: 'jeel@example.com',
      );

      final now = DateTime.now();
      final dobStr = "${now.year - 22}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

      final updated = profile.copyWith(
        dateOfBirth: dobStr,
        occupationType: 'student',
        organization: 'SAKEC Mumbai',
        roleOrDegree: 'B.Tech IT',
      );

      expect(updated.dateOfBirth, equals(dobStr));
      expect(updated.age, equals(22));
      expect(updated.occupationType, equals('student'));
      expect(updated.organization, equals('SAKEC Mumbai'));
      expect(updated.roleOrDegree, equals('B.Tech IT'));
    });
  });

  group('Per-User Scoped Isolated Emergency Contacts', () {
    test('User A and User B maintain completely isolated contacts lists', () async {
      final lovedOnes = LovedOnesService();

      // User A (Jeel)
      await lovedOnes.loadForUser('usr_jeel_01');
      expect(lovedOnes.contacts, isEmpty); // Clean slate, no dummy data!

      await lovedOnes.addContact(const LovedOneContact(
        id: 'contact_jeel_mom',
        name: 'Jeel Mom',
        phone: '+91 98765 00001',
        relation: 'Mother',
        priority: 1,
        category: 'Primary Responder',
      ));
      expect(lovedOnes.contacts.length, equals(1));
      expect(lovedOnes.contacts.first.name, equals('Jeel Mom'));

      // User B (Alice) logs in
      await lovedOnes.loadForUser('usr_alice_02');
      expect(lovedOnes.contacts, isEmpty); // Alice sees her own empty list, not Jeel's

      await lovedOnes.addContact(const LovedOneContact(
        id: 'contact_alice_sister',
        name: 'Alice Sister',
        phone: '+91 98765 00002',
        relation: 'Sister',
        priority: 1,
        category: 'Primary Responder',
      ));
      expect(lovedOnes.contacts.length, equals(1));
      expect(lovedOnes.contacts.first.name, equals('Alice Sister'));

      // User A (Jeel) logs back in
      await lovedOnes.loadForUser('usr_jeel_01');
      expect(lovedOnes.contacts.length, equals(1));
      expect(lovedOnes.contacts.first.name, equals('Jeel Mom')); // Restored correctly!
    });
  });

  group('Strict Authentication & Password Verification', () {
    test('signUpWithEmail rejects non-compliant passwords', () async {
      final auth = AuthService();
      final success = await auth.signUpWithEmail(
        name: 'Test User',
        username: 'testuser',
        email: 'test@example.com',
        phone: '+91 99999 88888',
        password: 'weak',
      );
      expect(success, isFalse);
    });

    test('signUpWithEmail registers compliant user and signInWithPassword strictly validates password', () async {
      final auth = AuthService();
      final signupSuccess = await auth.signUpWithEmail(
        name: 'Paramitha',
        username: 'paramitha_test',
        email: 'paramitha@example.com',
        phone: '+91 98765 43210',
        password: 'SecurePassword@2026',
      );
      expect(signupSuccess, isTrue);

      // Attempt login with WRONG password -> MUST FAIL
      final wrongPass = await auth.signInWithPassword(
        usernameOrEmail: 'paramitha_test',
        password: 'WrongPassword#999',
      );
      expect(wrongPass, isFalse);

      // Attempt login with random string on nonexistent account -> MUST FAIL
      final randomLogin = await auth.signInWithPassword(
        usernameOrEmail: 'random_nonexistent_user',
        password: 'AnyPassword@123',
      );
      expect(randomLogin, isFalse);

      // Attempt login with CORRECT password -> MUST SUCCEED
      final correctLogin = await auth.signInWithPassword(
        usernameOrEmail: 'paramitha_test',
        password: 'SecurePassword@2026',
      );
      expect(correctLogin, isTrue);
      expect(auth.currentUser.value?.username, equals('paramitha_test'));
    });
  });
}
