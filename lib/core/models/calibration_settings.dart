class CalibrationSettings {
  final String fakeCallerName;
  final String fakeCallerNumber;
  final String fakeCallTheme; // 'iOS' or 'Android'
  final String fakeCallRingtone; // 'Classic Marimba', 'Chime Glow', 'Urgent Pulse'
  final double homeRadiusMeters;
  final double homeLatitude;
  final double homeLongitude;
  final String homeLocationName;
  final double shakeSensitivity; // 1.0 (Low / Firm) to 5.0 (High / Sensitive)
  final bool autoTriggerSOSOnShake;

  const CalibrationSettings({
    this.fakeCallerName = 'Emergency Contact',
    this.fakeCallerNumber = '',
    this.fakeCallTheme = 'iOS',
    this.fakeCallRingtone = 'Classic Marimba',
    this.homeRadiusMeters = 500,
    this.homeLatitude = 0,
    this.homeLongitude = 0,
    this.homeLocationName = '',
    this.shakeSensitivity = 2.8,
    this.autoTriggerSOSOnShake = true,
  });

  CalibrationSettings copyWith({
    String? fakeCallerName,
    String? fakeCallerNumber,
    String? fakeCallTheme,
    String? fakeCallRingtone,
    double? homeRadiusMeters,
    double? homeLatitude,
    double? homeLongitude,
    String? homeLocationName,
    double? shakeSensitivity,
    bool? autoTriggerSOSOnShake,
  }) {
    return CalibrationSettings(
      fakeCallerName: fakeCallerName ?? this.fakeCallerName,
      fakeCallerNumber: fakeCallerNumber ?? this.fakeCallerNumber,
      fakeCallTheme: fakeCallTheme ?? this.fakeCallTheme,
      fakeCallRingtone: fakeCallRingtone ?? this.fakeCallRingtone,
      homeRadiusMeters: homeRadiusMeters ?? this.homeRadiusMeters,
      homeLatitude: homeLatitude ?? this.homeLatitude,
      homeLongitude: homeLongitude ?? this.homeLongitude,
      homeLocationName: homeLocationName ?? this.homeLocationName,
      shakeSensitivity: shakeSensitivity ?? this.shakeSensitivity,
      autoTriggerSOSOnShake: autoTriggerSOSOnShake ?? this.autoTriggerSOSOnShake,
    );
  }

  Map<String, dynamic> toJson() => {
        'fake_caller_name': fakeCallerName,
        'fake_caller_number': fakeCallerNumber,
        'fake_call_theme': fakeCallTheme,
        'fake_call_ringtone': fakeCallRingtone,
        'home_radius_meters': homeRadiusMeters,
        'home_latitude': homeLatitude,
        'home_longitude': homeLongitude,
        'home_location_name': homeLocationName,
        'shake_sensitivity': shakeSensitivity,
        'auto_trigger_sos_on_shake': autoTriggerSOSOnShake,
      };

  factory CalibrationSettings.fromJson(Map<String, dynamic> json) => CalibrationSettings(
        fakeCallerName: json['fake_caller_name'] ?? 'Emergency Contact',
        fakeCallerNumber: json['fake_caller_number'] ?? '',
        fakeCallTheme: json['fake_call_theme'] ?? 'iOS',
        fakeCallRingtone: json['fake_call_ringtone'] ?? 'Classic Marimba',
        homeRadiusMeters: (json['home_radius_meters'] as num?)?.toDouble() ?? 500.0,
        homeLatitude: (json['home_latitude'] as num?)?.toDouble() ?? 0,
        homeLongitude: (json['home_longitude'] as num?)?.toDouble() ?? 0,
        homeLocationName: json['home_location_name'] ?? '',
        shakeSensitivity: (json['shake_sensitivity'] as num?)?.toDouble() ?? 2.8,
        autoTriggerSOSOnShake: json['auto_trigger_sos_on_shake'] ?? true,
      );
}
