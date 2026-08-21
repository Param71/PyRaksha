class LovedOneContact {
  final String id;
  final String name;
  final String phone;
  final String relation;
  final int priority; // 1 (Highest / Immediate) to 5 (Standard)
  final String category; // 'Primary Responder' or 'Secondary Circle'
  final List<String> communicationChannels; // ['whatsapp', 'sms', 'telegram', 'instagram', 'call']
  final bool has15sBypass; // Whether this contact receives 15-second automatic SOS bypass
  final bool isOnline; // Simulated live safety heartbeat
  final String? avatarEmoji;
  final String? notes;

  const LovedOneContact({
    required this.id,
    required this.name,
    required this.phone,
    required this.relation,
    this.priority = 1,
    this.category = 'Primary Responder',
    this.communicationChannels = const ['whatsapp', 'sms', 'call'],
    this.has15sBypass = true,
    this.isOnline = true,
    this.avatarEmoji = '🌸',
    this.notes,
  });

  LovedOneContact copyWith({
    String? id,
    String? name,
    String? phone,
    String? relation,
    int? priority,
    String? category,
    List<String>? communicationChannels,
    bool? has15sBypass,
    bool? isOnline,
    String? avatarEmoji,
    String? notes,
  }) {
    return LovedOneContact(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      relation: relation ?? this.relation,
      priority: priority ?? this.priority,
      category: category ?? this.category,
      communicationChannels: communicationChannels ?? this.communicationChannels,
      has15sBypass: has15sBypass ?? this.has15sBypass,
      isOnline: isOnline ?? this.isOnline,
      avatarEmoji: avatarEmoji ?? this.avatarEmoji,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'relation': relation,
        'priority': priority,
        'category': category,
        'communication_channels': communicationChannels,
        'has_15s_bypass': has15sBypass,
        'is_online': isOnline,
        'avatar_emoji': avatarEmoji,
        'notes': notes,
      };

  factory LovedOneContact.fromJson(Map<String, dynamic> json) => LovedOneContact(
        id: json['id'] ?? 'contact_${DateTime.now().millisecondsSinceEpoch}',
        name: json['name'] ?? '',
        phone: json['phone'] ?? '',
        relation: json['relation'] ?? 'Family',
        priority: json['priority'] ?? 1,
        category: json['category'] ?? 'Primary Responder',
        communicationChannels: List<String>.from(json['communication_channels'] ?? ['whatsapp', 'sms', 'call']),
        has15sBypass: json['has_15s_bypass'] ?? true,
        isOnline: json['is_online'] ?? true,
        avatarEmoji: json['avatar_emoji'] ?? '🌸',
        notes: json['notes'],
      );
}
