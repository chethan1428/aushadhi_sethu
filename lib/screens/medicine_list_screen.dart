import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../models/medicine_model.dart';
import '../services/medicine_service.dart';
import '../utils/translations.dart'; 
import 'result_screen.dart';

class MedicineListScreen extends StatefulWidget {
  final String langCode;
  const MedicineListScreen({super.key, required this.langCode});

  @override
  State<MedicineListScreen> createState() => _MedicineListScreenState();
}

class _MedicineListScreenState extends State<MedicineListScreen> {
  final MedicineService _service = MedicineService();
  final FlutterTts _flutterTts = FlutterTts();
  List<MedicineModel> _meds = [];

  // THEME COLORS
  final Color _primaryGreen = const Color(0xFF2E7D32); 
  final Color _bgWhite = const Color(0xFFF5F9F6);      

  @override
  void initState() {
    super.initState();
    _loadMeds();
  }

  Future<void> _loadMeds() async {
    final list = await _service.getMedicines();
    setState(() => _meds = list);
  }

  Future<void> _speakSummary() async {
    await _flutterTts.setLanguage(widget.langCode);
    if (_meds.isEmpty) {
      await _flutterTts.speak(AppTranslations.get(widget.langCode, 'speak_no_meds'));
    } else {
      String template = AppTranslations.get(widget.langCode, 'speak_meds_count');
      await _flutterTts.speak(template.replaceAll('{count}', _meds.length.toString()));
    }
  }

  Future<void> _deleteMed(String id) async {
    final code = widget.langCode;
    bool? confirm = await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppTranslations.get(code, 'delete_title')),
        content: Text(AppTranslations.get(code, 'delete_msg')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(AppTranslations.get(code, 'cancel'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(AppTranslations.get(code, 'delete'), style: const TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
      await _service.deleteMedicine(id);
      _loadMeds(); 
    }
  }

  void _openDetails(MedicineModel med) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ResultScreen(
          langCode: widget.langCode,
          doctorMedicine: med, 
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.langCode;
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: _bgWhite,
      extendBodyBehindAppBar: true,

      appBar: AppBar(
        backgroundColor: _primaryGreen,
        elevation: 0,
        title: Text(AppTranslations.get(code, 'your_meds'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.white,
        foregroundColor: Colors.grey[800],
        elevation: 4,
        onPressed: _speakSummary,
        child: const Icon(Icons.volume_up),
      ),

      body: Stack(
        alignment: Alignment.center,
        children: [
          // --- 1. WATERMARK BACKGROUND ---
          Positioned(
            top: size.height * 0.25, 
            child: Opacity(
              opacity: 0.08, 
              child: Image.asset(
                'assets/logo.jpg',
                width: size.width * 0.9,
                fit: BoxFit.contain,
              ),
            ),
          ),

          // --- 2. LIST CONTENT ---
          SafeArea(
            child: _meds.isEmpty 
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.medication_liquid_outlined, size: 80, color: Colors.grey[400]),
                      const SizedBox(height: 20),
                      Text(
                        AppTranslations.get(code, 'no_active_meds'), 
                        style: TextStyle(color: Colors.grey[600], fontSize: 18, fontWeight: FontWeight.w500)
                      ),
                    ],
                  ),
                ) 
              : ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: _meds.length,
                  itemBuilder: (context, index) {
                    final med = _meds[index];
                    bool isActive = med.checkIsStillActive();

                    return Card(
                      color: Colors.white,
                      elevation: 3,
                      shadowColor: Colors.black.withOpacity(0.1),
                      margin: const EdgeInsets.only(bottom: 15),
                      shape: RoundedRectangleBorder(
                        side: BorderSide(color: isActive ? _primaryGreen.withOpacity(0.5) : Colors.red.withOpacity(0.3), width: 1.5),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                        onTap: () => _openDetails(med),
                        leading: CircleAvatar(
                          radius: 24,
                          backgroundColor: isActive ? _primaryGreen.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                          child: Icon(
                            isActive ? Icons.check_circle : Icons.history, 
                            color: isActive ? _primaryGreen : Colors.red
                          ),
                        ),
                        title: Text(
                          med.name, 
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.grey[800])
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(Icons.circle, size: 6, color: Colors.grey[400]),
                                const SizedBox(width: 6),
                                Text(
                                  "${med.dosage} Tablet(s)", 
                                  style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.w500)
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "${AppTranslations.get(code, 'timings')}: ${med.timings.join(', ')}",
                              style: TextStyle(color: Colors.grey[600], fontSize: 13),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: isActive ? Colors.blue[50] : Colors.red[50],
                                borderRadius: BorderRadius.circular(4)
                              ),
                              child: Text(
                                isActive ? "${med.durationDays} ${AppTranslations.get(code, 'days_left')}" : AppTranslations.get(code, 'expired'), 
                                style: TextStyle(
                                  color: isActive ? Colors.blue[800] : Colors.red[800], 
                                  fontSize: 12, fontWeight: FontWeight.bold
                                )
                              ),
                            ),
                          ],
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                          onPressed: () => _deleteMed(med.id),
                        ),
                      ),
                    );
                  },
                ),
          ),
        ],
      ),
    );
  }
}