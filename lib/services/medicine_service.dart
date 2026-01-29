import 'package:shared_preferences/shared_preferences.dart';
import '../models/medicine_model.dart';

class MedicineService {
  static const String _key = 'saved_medicines';

  Future<void> addMedicine(MedicineModel med) async {
    final prefs = await SharedPreferences.getInstance();
    List<MedicineModel> list = await getMedicines();
    list.add(med);
    List<String> encoded = list.map((e) => e.toJson()).toList();
    await prefs.setStringList(_key, encoded);
  }

  // NEW: Delete Logic
  Future<void> deleteMedicine(String id) async {
    final prefs = await SharedPreferences.getInstance();
    List<MedicineModel> list = await getMedicines();
    
    // Remove the item with matching ID
    list.removeWhere((med) => med.id == id);
    
    List<String> encoded = list.map((e) => e.toJson()).toList();
    await prefs.setStringList(_key, encoded);
  }

  Future<List<MedicineModel>> getMedicines() async {
    final prefs = await SharedPreferences.getInstance();
    List<String>? list = prefs.getStringList(_key);
    if (list == null) return [];
    return list.map((e) => MedicineModel.fromJson(e)).toList();
  }

  Future<MedicineModel?> findActiveMatch(String scannedName) async {
    List<MedicineModel> all = await getMedicines();
    String cleanScan = scannedName.toLowerCase().replaceAll(RegExp(r'[^\w\s]'), '');
    
    for (var med in all) {
      if (!med.isActive || !med.checkIsStillActive()) continue;
      if (cleanScan.contains(med.name.toLowerCase())) return med;
    }
    return null;
  }
}