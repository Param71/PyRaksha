import 'dart:convert';

class UserProfile {
  final String id;
  final String name;
  final String username;
  final String email;
  final String phone;
  final String loginMethod; // 'phone', 'email', 'google'
  final String accountRole; // 'user' or 'guardian'
  final String onboardingStep; // 'not_started', 'otp', 'biometric', 'vicinity', 'dossier', 'guardians', 'complete'
  final String? avatarUrl;
  final int avatarIndex; // 0 to 5 default avatars
  final String bloodGroup;
  final int age;
  final String dateOfBirth; // 'YYYY-MM-DD'
  final String occupationType; // 'student', 'working', 'other'
  final String organization; // College / Company / Workplace name
  final String roleOrDegree; // Course / Department / Designation
  final String height;
  final int heightCm;
  final String safetyKey;
  final String emergencyNotes; // responder_notes
  final String medicalNotes; // medical_allergies
  final String homeAddress;
  final int homeRadiusM;
  final bool isVerifiedWoman;
  final String verificationMethod; // 'selfie_scan', 'verified_citizen', 'unverified', 'pending'
  final String verificationDate;
  final bool isLocationSharingEnabled;
  final bool isNotificationScannerEnabled;
  final String registeredAt;
  final String bio;
  final String websiteUrl;

  UserProfile({
    required this.id,
    required this.name,
    required this.username,
    this.email = '',
    this.phone = '',
    this.loginMethod = 'email',
    this.accountRole = 'user',
    this.onboardingStep = 'complete',
    this.avatarUrl,
    this.avatarIndex = 0,
    this.bloodGroup = 'O+',
    this.age = 0,
    this.dateOfBirth = '',
    this.occupationType = 'student',
    this.organization = '',
    this.roleOrDegree = '',
    this.height = '',
    this.heightCm = 0,
    this.safetyKey = '7788',
    this.emergencyNotes = '',
    this.medicalNotes = '',
    this.homeAddress = '',
    this.homeRadiusM = 500,
    this.isVerifiedWoman = true,
    this.verificationMethod = 'selfie_scan',
    this.verificationDate = '',
    this.isLocationSharingEnabled = true,
    this.isNotificationScannerEnabled = true,
    this.registeredAt = '',
    this.bio = '',
    this.websiteUrl = '',
  });

  /// Calculate live age from date of birth (format: 'YYYY-MM-DD')
  static int calculateAge(String dobStr) {
    if (dobStr.trim().isEmpty) return 0;
    try {
      final dob = DateTime.parse(dobStr.trim());
      final now = DateTime.now();
      int age = now.year - dob.year;
      if (now.month < dob.month || (now.month == dob.month && now.day < dob.day)) {
        age--;
      }
      return age > 0 ? age : 0;
    } catch (_) {
      return 0;
    }
  }

  UserProfile copyWith({
    String? id,
    String? name,
    String? username,
    String? email,
    String? phone,
    String? loginMethod,
    String? accountRole,
    String? onboardingStep,
    String? avatarUrl,
    int? avatarIndex,
    String? bloodGroup,
    int? age,
    String? dateOfBirth,
    String? occupationType,
    String? organization,
    String? roleOrDegree,
    String? height,
    int? heightCm,
    String? safetyKey,
    String? emergencyNotes,
    String? medicalNotes,
    String? homeAddress,
    int? homeRadiusM,
    bool? isVerifiedWoman,
    String? verificationMethod,
    String? verificationDate,
    bool? isLocationSharingEnabled,
    bool? isNotificationScannerEnabled,
    String? registeredAt,
    String? bio,
    String? websiteUrl,
    bool clearAvatarUrl = false,
  }) {
    final computedAge = (dateOfBirth != null && dateOfBirth.isNotEmpty)
        ? calculateAge(dateOfBirth)
        : (age ?? this.age);

    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      username: username ?? this.username,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      loginMethod: loginMethod ?? this.loginMethod,
      accountRole: accountRole ?? this.accountRole,
      onboardingStep: onboardingStep ?? this.onboardingStep,
      avatarUrl: clearAvatarUrl ? null : (avatarUrl ?? this.avatarUrl),
      avatarIndex: avatarIndex ?? this.avatarIndex,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      age: computedAge,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      occupationType: occupationType ?? this.occupationType,
      organization: organization ?? this.organization,
      roleOrDegree: roleOrDegree ?? this.roleOrDegree,
      height: height ?? this.height,
      heightCm: heightCm ?? this.heightCm,
      safetyKey: safetyKey ?? this.safetyKey,
      emergencyNotes: emergencyNotes ?? this.emergencyNotes,
      medicalNotes: medicalNotes ?? this.medicalNotes,
      homeAddress: homeAddress ?? this.homeAddress,
      homeRadiusM: homeRadiusM ?? this.homeRadiusM,
      isVerifiedWoman: isVerifiedWoman ?? this.isVerifiedWoman,
      verificationMethod: verificationMethod ?? this.verificationMethod,
      verificationDate: verificationDate ?? this.verificationDate,
      isLocationSharingEnabled: isLocationSharingEnabled ?? this.isLocationSharingEnabled,
      isNotificationScannerEnabled: isNotificationScannerEnabled ?? this.isNotificationScannerEnabled,
      registeredAt: registeredAt ?? this.registeredAt,
      bio: bio ?? this.bio,
      websiteUrl: websiteUrl ?? this.websiteUrl,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'full_name': name,
        'username': username,
        'email': email,
        'phone': phone,
        'login_method': loginMethod,
        'account_role': accountRole,
        'onboarding_step': onboardingStep,
        'avatar_url': avatarUrl,
        'avatar_index': avatarIndex,
        'blood_group': bloodGroup,
        'age': age,
        'date_of_birth': dateOfBirth,
        'occupation_type': occupationType,
        'organization': organization,
        'role_or_degree': roleOrDegree,
        'height': height,
        'height_cm': heightCm,
        'safety_key': safetyKey,
        'responder_notes': emergencyNotes,
        'medical_allergies': medicalNotes,
        'home_address': homeAddress,
        'home_radius_m': homeRadiusM,
        'is_verified_woman': isVerifiedWoman,
        'verification_method': verificationMethod,
        'verification_date': verificationDate,
        'is_location_sharing_enabled': isLocationSharingEnabled,
        'is_notification_scanner_enabled': isNotificationScannerEnabled,
        'registered_at': registeredAt,
        'bio': bio,
        'website_url': websiteUrl,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final dob = (json['date_of_birth'] ?? '').toString();
    int parsedAge = 0;
    if (dob.isNotEmpty) {
      parsedAge = calculateAge(dob);
    } else if (json['age'] != null) {
      parsedAge = json['age'] is int ? json['age'] : (int.tryParse(json['age'].toString()) ?? 0);
    }

    return UserProfile(
      id: json['id'] ?? 'user_${DateTime.now().millisecondsSinceEpoch}',
      name: json['full_name'] ?? json['name'] ?? '',
      username: json['username'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'] ?? '',
      loginMethod: json['login_method'] ?? (json['email'] != null && (json['email'] as String).isNotEmpty ? 'email' : 'phone'),
      accountRole: json['account_role'] ?? 'user',
      onboardingStep: json['onboarding_step'] ?? 'complete',
      avatarUrl: json['avatar_url'],
      avatarIndex: json['avatar_index'] ?? 0,
      bloodGroup: json['blood_group'] ?? 'O+',
      age: parsedAge,
      dateOfBirth: dob,
      occupationType: json['occupation_type'] ?? 'student',
      organization: json['organization'] ?? '',
      roleOrDegree: json['role_or_degree'] ?? '',
      height: json['height'] ?? '',
      heightCm: json['height_cm'] is int ? json['height_cm'] : (int.tryParse(json['height_cm']?.toString() ?? '0') ?? 0),
      safetyKey: json['safety_key'] ?? '7788',
      emergencyNotes: json['responder_notes'] ?? json['emergency_notes'] ?? '',
      medicalNotes: json['medical_allergies'] ?? json['medical_notes'] ?? '',
      homeAddress: json['home_address'] ?? '',
      homeRadiusM: json['home_radius_m'] ?? 500,
      isVerifiedWoman: json['is_verified_woman'] ?? true,
      verificationMethod: json['verification_method'] ?? 'selfie_scan',
      verificationDate: json['verification_date'] ?? '',
      isLocationSharingEnabled: json['is_location_sharing_enabled'] ?? true,
      isNotificationScannerEnabled: json['is_notification_scanner_enabled'] ?? true,
      registeredAt: json['registered_at'] ?? '',
      bio: json['bio'] ?? '',
      websiteUrl: json['website_url'] ?? '',
    );
  }

  String toJsonString() => jsonEncode(toJson());

  factory UserProfile.fromJsonString(String jsonStr) =>
      UserProfile.fromJson(jsonDecode(jsonStr) as Map<String, dynamic>);

  factory UserProfile.defaultProfile() => UserProfile(
        id: 'usr_guest',
        name: 'Guest User',
        username: 'guest',
        email: '',
        phone: '',
        loginMethod: 'email',
        onboardingStep: 'complete',
        safetyKey: '7788',
        bloodGroup: 'O+',
        age: 0,
        dateOfBirth: '',
        occupationType: 'student',
        organization: '',
        roleOrDegree: '',
        height: '',
        heightCm: 0,
        emergencyNotes: '',
        medicalNotes: '',
        homeAddress: '',
        homeRadiusM: 500,
        isVerifiedWoman: true,
        verificationMethod: 'selfie_scan',
        verificationDate: '',
        avatarIndex: 0,
      );
}
