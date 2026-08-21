class BlackBoxEntry {
  final String id;
  final DateTime timestamp;
  final String type; // 'gps_trace', 'ambient_audio', 'burst_photo', 'transit_plate'
  final String title;
  final String summary;
  final String locationCoordinates;
  final String locationLabel;
  final String? audioDuration;
  final String? photoUrl;
  final bool isEncrypted;

  const BlackBoxEntry({
    required this.id,
    required this.timestamp,
    required this.type,
    required this.title,
    required this.summary,
    required this.locationCoordinates,
    required this.locationLabel,
    this.audioDuration,
    this.photoUrl,
    this.isEncrypted = true,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'timestamp': timestamp.toIso8601String(),
        'type': type,
        'title': title,
        'summary': summary,
        'location_coordinates': locationCoordinates,
        'location_label': locationLabel,
        'audio_duration': audioDuration,
        'photo_url': photoUrl,
        'is_encrypted': isEncrypted,
      };

  factory BlackBoxEntry.fromJson(Map<String, dynamic> json) => BlackBoxEntry(
        id: json['id'] ?? 'entry_${DateTime.now().millisecondsSinceEpoch}',
        timestamp: DateTime.tryParse(json['timestamp'] ?? '') ?? DateTime.now(),
        type: json['type'] ?? 'gps_trace',
        title: json['title'] ?? 'Encrypted Safety Record',
        summary: json['summary'] ?? 'Encrypted sensory snapshot',
        locationCoordinates: json['location_coordinates'] ?? 'Unknown',
        locationLabel: json['location_label'] ?? 'Unknown Location',
        audioDuration: json['audio_duration'],
        photoUrl: json['photo_url'],
        isEncrypted: json['is_encrypted'] ?? true,
      );
}
