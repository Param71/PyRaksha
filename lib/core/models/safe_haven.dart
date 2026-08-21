class SafeHaven {
  final String id;
  final String name;
  final String category; // police_station, pink_booth, hospital_24x7, pharmacy_24x7, fuel_station
  final double latitude;
  final double longitude;
  final String address;
  final String contactPhone;
  final bool open24x7;
  final double distanceMeters;

  SafeHaven({
    required this.id,
    required this.name,
    required this.category,
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.contactPhone,
    this.open24x7 = true,
    this.distanceMeters = 0.0,
  });

  factory SafeHaven.fromJson(Map<String, dynamic> json) => SafeHaven(
    id: json['id'] ?? '',
    name: json['name'] ?? '',
    category: json['category'] ?? 'police_station',
    latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
    longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
    address: json['address'] ?? '',
    contactPhone: json['contact_phone'] ?? '',
    open24x7: json['open_24x7'] ?? true,
    distanceMeters: (json['distance_meters'] as num?)?.toDouble() ?? 0.0,
  );
}
