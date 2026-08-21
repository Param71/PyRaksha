class WhisperPin {
  final String id;
  final String title;
  final String category; // 'Broken Streetlights', 'Harassment Hotspot', 'Safe & Busy at Night', 'Isolated Transit Stop'
  final double latitude;
  final double longitude;
  final String locationLabel;
  final int upvotes;
  final DateTime createdAt;
  final bool isUserUpvoted;

  const WhisperPin({
    required this.id,
    required this.title,
    required this.category,
    required this.latitude,
    required this.longitude,
    required this.locationLabel,
    this.upvotes = 1,
    required this.createdAt,
    this.isUserUpvoted = false,
  });

  WhisperPin copyWith({
    String? id,
    String? title,
    String? category,
    double? latitude,
    double? longitude,
    String? locationLabel,
    int? upvotes,
    DateTime? createdAt,
    bool? isUserUpvoted,
  }) {
    return WhisperPin(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      locationLabel: locationLabel ?? this.locationLabel,
      upvotes: upvotes ?? this.upvotes,
      createdAt: createdAt ?? this.createdAt,
      isUserUpvoted: isUserUpvoted ?? this.isUserUpvoted,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'latitude': latitude,
        'longitude': longitude,
        'location_label': locationLabel,
        'upvotes': upvotes,
        'created_at': createdAt.toIso8601String(),
        'is_user_upvoted': isUserUpvoted,
      };

  factory WhisperPin.fromJson(Map<String, dynamic> json) => WhisperPin(
        id: json['id'] ?? 'pin_${DateTime.now().millisecondsSinceEpoch}',
        title: json['title'] ?? '',
        category: json['category'] ?? 'Broken Streetlights',
        latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
        longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
        locationLabel: json['location_label'] ?? 'Nearby',
        upvotes: json['upvotes'] ?? 1,
        createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
        isUserUpvoted: json['is_user_upvoted'] ?? false,
      );
}
