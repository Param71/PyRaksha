
class EmergencyContact {
  final String id;
  final String name;
  final String phone;
  final String relationship;
  final bool isPrimary;
  final bool receiveWhatsApp;
  final bool receiveVoiceCall;
  final bool receiveSms;

  EmergencyContact({
    required this.id,
    required this.name,
    required this.phone,
    this.relationship = 'Guardian',
    this.isPrimary = false,
    this.receiveWhatsApp = true,
    this.receiveVoiceCall = true,
    this.receiveSms = true,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'contact_name': name,
    'phone_number': phone,
    'relationship': relationship,
    'is_primary': isPrimary,
    'receive_whatsapp': receiveWhatsApp,
    'receive_voice_call': receiveVoiceCall,
    'receive_sms': receiveSms,
  };

  factory EmergencyContact.fromJson(Map<String, dynamic> json) => EmergencyContact(
    id: json['id'] ?? '',
    name: json['contact_name'] ?? json['name'] ?? '',
    phone: json['phone_number'] ?? json['phone'] ?? '',
    relationship: json['relationship'] ?? 'Guardian',
    isPrimary: json['is_primary'] ?? false,
    receiveWhatsApp: json['receive_whatsapp'] ?? true,
    receiveVoiceCall: json['receive_voice_call'] ?? true,
    receiveSms: json['receive_sms'] ?? true,
  );
}
