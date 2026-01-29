import 'dart:convert';

class MedicineModel {
  final String id;
  final String name;
  final String dosage;
  final List<String> timings;
  final int durationDays;
  final DateTime startDate;
  final bool isActive;

  // NEW FIELDS (Optional, because custom meds might not have them)
  final String? generic;
  final List<String>? treats;
  final String? warning;
  final double? price; 

  MedicineModel({
    required this.id,
    required this.name,
    required this.dosage,
    required this.timings,
    required this.durationDays,
    required this.startDate,
    this.isActive = true,
    this.generic,
    this.treats,
    this.warning,
    this.price,
  });

  bool checkIsStillActive() {
    final endDate = startDate.add(Duration(days: durationDays));
    return DateTime.now().isBefore(endDate);
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'dosage': dosage,
      'timings': timings,
      'durationDays': durationDays,
      'startDate': startDate.toIso8601String(),
      'isActive': isActive,
      // Save new fields
      'generic': generic,
      'treats': treats,
      'warning': warning,
      'price': price,
    };
  }

  factory MedicineModel.fromMap(Map<String, dynamic> map) {
    return MedicineModel(
      id: map['id'],
      name: map['name'],
      dosage: map['dosage'],
      timings: List<String>.from(map['timings']),
      durationDays: map['durationDays'],
      startDate: DateTime.parse(map['startDate']),
      isActive: map['isActive'],
      // Load new fields
      generic: map['generic'],
      treats: map['treats'] != null ? List<String>.from(map['treats']) : null,
      warning: map['warning'],
      price: map['price']?.toDouble(),
    );
  }

  String toJson() => json.encode(toMap());
  factory MedicineModel.fromJson(String source) => MedicineModel.fromMap(json.decode(source));
}