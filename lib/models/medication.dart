import 'dart:convert';

class Medication {
  final String id;
  final String name;
  final String dose;
  final int hour;
  final int minute;

  Medication({
    required this.id,
    required this.name,
    required this.dose,
    required this.hour,
    required this.minute,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'dose': dose,
      'hour': hour,
      'minute': minute,
    };
  }

  factory Medication.fromMap(Map<String, dynamic> map) {
    return Medication(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      dose: map['dose'] ?? '',
      hour: map['hour'] ?? 8,
      minute: map['minute'] ?? 0,
    );
  }

  String toJson() => json.encode(toMap());

  factory Medication.fromJson(String source) =>
      Medication.fromMap(json.decode(source));
}
