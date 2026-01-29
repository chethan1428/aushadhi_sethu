import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/translations.dart';
import '../services/medicine_service.dart'; // REQUIRED for medicine data
import '../models/medicine_model.dart';     // REQUIRED for model
import 'scan_screen.dart'; 
import 'doctor_entry_screen.dart';
import 'medicine_list_screen.dart'; 

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with RouteAware {
  String _currentLang = 'en-IN';
  final FlutterTts _flutterTts = FlutterTts();
  final MedicineService _medicineService = MedicineService();
  List<MedicineModel> _allMeds = [];

  // Map Language Code to "First Alphabet"
  final Map<String, String> _langChars = {
    'en-IN': 'A', 'hi-IN': 'अ', 'kn-IN': 'ಅ', 'ta-IN': 'அ',
  };

  // Map Language Code to Full Name
  final Map<String, String> _langNames = {
    'en-IN': 'English', 'hi-IN': 'हिंदी (Hindi)', 'kn-IN': 'ಕನ್ನಡ (Kannada)', 'ta-IN': 'தமிழ் (Tamil)',
  };

  // THEME COLORS
  final Color _primaryGreen = const Color(0xFF2E7D32); 
  final Color _bgWhite = const Color(0xFFF5F9F6);      

  @override
  void initState() {
    super.initState();
    _loadLanguage();
    _loadMedicines(); // Load meds on startup
  }

  // Reload medicines whenever we come back to this screen
  void _refreshData() {
    _loadMedicines();
    setState(() {});
  }

  Future<void> _loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _currentLang = prefs.getString('language_code') ?? 'en-IN';
    });
  }

  Future<void> _loadMedicines() async {
    List<MedicineModel> meds = await _medicineService.getMedicines();
    // Only keep active ones
    setState(() {
      _allMeds = meds.where((m) => m.isActive && m.checkIsStillActive()).toList();
    });
  }

  Future<void> _changeLanguage(String newLang) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language_code', newLang);
    setState(() => _currentLang = newLang);
  }

  void _speakPageContent() async {
    await _flutterTts.setLanguage(_currentLang);
    String text = "${AppTranslations.get(_currentLang, 'welcome_title')}.";
    
    // Add info about upcoming meds to speech
    List<MedicineModel> upcoming = _getUpcomingMeds();
    if (upcoming.isNotEmpty) {
      text += " You have ${upcoming.length} medicines to take now.";
    } else {
      text += " No medicines pending for this time.";
    }
    
    await _flutterTts.speak(text);
  }

  // --- LOGIC: Find meds for Current Time ---
  List<MedicineModel> _getUpcomingMeds() {
    int hour = DateTime.now().hour;
    String timeKey = '';

    // Simple Logic: 
    // < 12:00 = Morning
    // 12:00 - 17:00 = Afternoon
    // > 17:00 = Evening
    if (hour < 12) {
      timeKey = AppTranslations.get(_currentLang, 'morn');
    } else if (hour < 17) {
      timeKey = AppTranslations.get(_currentLang, 'aft');
    } else {
      timeKey = AppTranslations.get(_currentLang, 'eve');
    }

    // Filter meds that contain this time string
    return _allMeds.where((m) => m.timings.contains(timeKey)).toList();
  }

  String _getCurrentPhaseName() {
    int hour = DateTime.now().hour;
    if (hour < 12) return AppTranslations.get(_currentLang, 'morn');
    if (hour < 17) return AppTranslations.get(_currentLang, 'aft');
    return AppTranslations.get(_currentLang, 'eve');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgWhite,
      extendBodyBehindAppBar: true, 
      
      appBar: AppBar(
        backgroundColor: _primaryGreen,
        elevation: 4,
        title: Text(
          AppTranslations.get(_currentLang, 'app_title'),
          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: "Change Language",
            onSelected: _changeLanguage,
            offset: const Offset(0, 50),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 8),
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white, 
              ),
              child: Text(
                _langChars[_currentLang] ?? 'A', 
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _primaryGreen),
              ),
            ),
            itemBuilder: (context) => _langNames.entries.map((entry) => PopupMenuItem(value: entry.key, child: Text(entry.value))).toList(),
          ),
          
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white, 
                foregroundColor: _primaryGreen,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              icon: const Icon(Icons.medical_services_outlined, size: 18),
              label: Text(AppTranslations.get(_currentLang, 'your_meds'), style: const TextStyle(fontWeight: FontWeight.bold)),
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => MedicineListScreen(langCode: _currentLang)))
                    .then((_) => _refreshData()); // Refresh on return
              },
            ),
          ),
        ],
      ),

      body: Stack(
        fit: StackFit.expand,
        children: [
          // --- 1. CLEARER WATERMARK ---
          Positioned.fill(
            child: Opacity(
              opacity: 0.10, // Increased clarity (was 0.08)
              child: Image.asset(
                'assets/logo.jpg',
                fit: BoxFit.contain, // Fit inside nicely
              ),
            ),
          ),
          // REMOVED BLUR FILTER so it is sharper

          // --- 2. MAIN CONTENT ---
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 80), 
                  
                  // BIGGER CENTRAL LOGO
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(color: _primaryGreen.withOpacity(0.2), width: 4),
                      boxShadow: [
                        BoxShadow(color: _primaryGreen.withOpacity(0.15), blurRadius: 30, spreadRadius: 5)
                      ]
                    ),
                    padding: const EdgeInsets.all(4),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/logo.jpg', 
                        height: 200, // INCREASED SIZE
                        width: 200,  // INCREASED SIZE
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 20),
                  
                  Text(
                    AppTranslations.get(_currentLang, 'welcome_title'),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.grey[800]),
                  ),
                  Text(
                    AppTranslations.get(_currentLang, 'welcome_subtitle'),
                    style: TextStyle(color: Colors.grey[600], fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                  
                  const SizedBox(height: 30),

                  // --- NEW: UPCOMING MEDICINE CARD ---
                  _buildUpcomingCard(),

                  const SizedBox(height: 30),
                  
                  // DOCTOR BUTTON
                  SizedBox(
                    width: double.infinity,
                    height: 60,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryGreen,
                        foregroundColor: Colors.white,
                        elevation: 6,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                      onPressed: () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => DoctorEntryScreen(langCode: _currentLang)))
                            .then((_) => _refreshData());
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.add_circle_outline, size: 28),
                          const SizedBox(width: 12),
                          Text(
                            AppTranslations.get(_currentLang, 'doctor_btn'),
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),

      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton(
            heroTag: "speak",
            mini: true,
            backgroundColor: Colors.white,
            foregroundColor: Colors.grey[800],
            onPressed: _speakPageContent,
            child: const Icon(Icons.volume_up),
          ),
          const SizedBox(height: 16),
          FloatingActionButton.large(
            heroTag: "scan",
            backgroundColor: _primaryGreen,
            foregroundColor: Colors.white,
            onPressed: () {
               Navigator.push(context, MaterialPageRoute(builder: (_) => ScanScreen(langCode: _currentLang)));
            },
            child: const Icon(Icons.qr_code_scanner, size: 40),
          ),
        ],
      ),
    );
  }

  // --- WIDGET: Upcoming Dose ---
  Widget _buildUpcomingCard() {
    List<MedicineModel> upcoming = _getUpcomingMeds();
    String phase = _getCurrentPhaseName();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _primaryGreen.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5))
        ]
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.access_time_filled, color: _primaryGreen),
              const SizedBox(width: 10),
              Text(
                "Upcoming: $phase", // Shows "Upcoming: Morning" etc.
                style: TextStyle(color: _primaryGreen, fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ],
          ),
          const Divider(),
          if (upcoming.isEmpty)
             const Padding(
               padding: EdgeInsets.symmetric(vertical: 8.0),
               child: Text("No medicines scheduled for this time.", style: TextStyle(color: Colors.grey)),
             )
          else
            ...upcoming.map((med) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4.0),
              child: Row(
                children: [
                  const Icon(Icons.circle, size: 8, color: Colors.orange),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "${med.name} (${med.dosage})",
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                    ),
                  ),
                ],
              ),
            )),
        ],
      ),
    );
  }
}