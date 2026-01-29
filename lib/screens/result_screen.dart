import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../models/medicine_model.dart';
import '../utils/translations.dart';
import '../services/ai_search_service.dart';

class ResultScreen extends StatefulWidget {
  final String langCode;
  final MedicineModel? doctorMedicine; 
  final Map<String, dynamic>? databaseMedicine; 

  const ResultScreen({super.key, required this.langCode, this.doctorMedicine, this.databaseMedicine});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  final FlutterTts _flutterTts = FlutterTts();
  final AISearchService _aiService = AISearchService();
  bool _isSpeaking = false;

  // THEME COLORS
  final Color _primaryGreen = const Color(0xFF2E7D32); 
  final Color _bgWhite = const Color(0xFFF5F9F6);      

  @override
  void initState() {
    super.initState();
    _aiService.initialize();
  }

  Future<void> _speak() async {
    if (_isSpeaking) {
      await _flutterTts.stop();
      setState(() => _isSpeaking = false);
      return;
    }

    setState(() => _isSpeaking = true);
    await _flutterTts.setLanguage(widget.langCode);
    String text = "";

    if (widget.doctorMedicine != null) {
      text = "Active Prescription Found. ${widget.doctorMedicine!.name}. Take ${widget.doctorMedicine!.dosage} tablet in ${widget.doctorMedicine!.timings.join(', ')}.";
    } else {
      final d = widget.databaseMedicine!;
      String template = AppTranslations.get(widget.langCode, 'speak_template');
      String treats = (d['treats'] is List) ? (d['treats'] as List).join(", ") : d['treats'].toString();
      String warning = d['warning'] ?? "None"; 
      
      text = template
          .replaceAll('{name}', d['name'])
          .replaceAll('{generic}', d['generic'])
          .replaceAll('{treats}', treats)
          .replaceAll('{warning}', warning) 
          .replaceAll('{price}', d['jan_aushadhi_price'].toString());
    }
    
    await _flutterTts.speak(text);
    
    _flutterTts.setCompletionHandler(() {
      if(mounted) setState(() => _isSpeaking = false);
    });
  }

  @override
  void dispose() {
    _flutterTts.stop();
    super.dispose();
  }

  // --- FEATURE: Similar Medicines ---
  void _showSimilarMedicines(BuildContext context) {
    if (widget.databaseMedicine == null) return;
    
    List<Map<String, dynamic>> similar = _aiService.findSimilarMedicines(widget.databaseMedicine!);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white, 
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      isScrollControlled: true, 
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.6,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                AppTranslations.get(widget.langCode, 'similar_title'),
                style: TextStyle(color: _primaryGreen, fontSize: 22, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 15),
              Expanded(
                child: similar.isEmpty 
                  ? Center(child: Text("No similar medicines found.", style: TextStyle(color: Colors.grey[600])))
                  : ListView.builder(
                      itemCount: similar.length,
                      itemBuilder: (context, index) {
                        final med = similar[index];
                        return Card(
                          color: Colors.white,
                          elevation: 2,
                          margin: const EdgeInsets.only(bottom: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          child: ListTile(
                            leading: Icon(Icons.medication, color: _primaryGreen),
                            title: Text(med['name'], style: TextStyle(color: Colors.grey[800], fontWeight: FontWeight.bold)),
                            subtitle: Text("Price: ₹${med['jan_aushadhi_price']}", style: TextStyle(color: Colors.green[700])),
                            trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey[400]),
                            // --- CLICK ACTION ADDED HERE ---
                            onTap: () {
                              // 1. Close the Bottom Sheet
                              Navigator.pop(context);
                              
                              // 2. Navigate to the Details Page for THIS medicine
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ResultScreen(
                                    langCode: widget.langCode,
                                    databaseMedicine: med, // Pass the similar medicine data
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
                ),
                onPressed: () => Navigator.pop(context),
                child: Text(AppTranslations.get(widget.langCode, 'close')),
              )
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isDoc = widget.doctorMedicine != null;
    final code = widget.langCode;
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: _bgWhite,
      extendBodyBehindAppBar: true,

      appBar: AppBar(
        backgroundColor: _primaryGreen,
        elevation: 0,
        title: Text(AppTranslations.get(code, 'med_details'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.white,
        foregroundColor: Colors.grey[800],
        elevation: 4,
        onPressed: _speak,
        child: Icon(_isSpeaking ? Icons.stop : Icons.volume_up),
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

          // --- 2. MAIN CONTENT ---
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: isDoc 
                ? _buildDoctorView()
                : _buildDatabaseView(context, code),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDoctorView() {
    final med = widget.doctorMedicine!;
    final code = widget.langCode;
    bool hasRichData = med.generic != null || med.warning != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildCard(AppTranslations.get(code, 'active_prescription'), med.name, Colors.green),
        _buildCard(AppTranslations.get(code, 'dosage'), "${med.dosage} Tablet(s)", Colors.blueGrey),
        _buildCard(AppTranslations.get(code, 'timings'), med.timings.join(', '), Colors.orange),
        _buildCard(AppTranslations.get(code, 'duration'), "${med.durationDays} ${AppTranslations.get(code, 'days_left')}", Colors.blue),

        if (hasRichData) ...[
          const SizedBox(height: 20),
          Divider(color: Colors.grey[300], thickness: 1),
          const SizedBox(height: 10),
          
          if (med.warning != null && med.warning!.isNotEmpty)
            _buildCard(AppTranslations.get(code, 'warning'), med.warning!, Colors.redAccent),
          if (med.generic != null)
            _buildCard(AppTranslations.get(code, 'generic'), med.generic!, Colors.purpleAccent),
          if (med.treats != null && med.treats!.isNotEmpty)
             _buildCard(AppTranslations.get(code, 'treats'), med.treats!.join(", "), Colors.teal),
          if (med.price != null)
             _buildCard(AppTranslations.get(code, 'approx_price'), "₹${med.price}", Colors.green[800]!),
        ]
      ],
    );
  }

  Widget _buildDatabaseView(BuildContext context, String code) {
    final d = widget.databaseMedicine!;
    String treats = (d['treats'] is List) ? (d['treats'] as List).join("\n") : d['treats'].toString();
    String warning = d['warning'] ?? "No specific warnings.";

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Name (Prominent)
        Container(
          padding: const EdgeInsets.all(20),
          margin: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: _primaryGreen.withOpacity(0.3)),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))]
          ),
          child: Column(
            children: [
              Text(
                d['name'], 
                style: TextStyle(color: _primaryGreen, fontSize: 24, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 5),
              Text(AppTranslations.get(code, 'name'), style: TextStyle(color: Colors.grey[500], fontSize: 12)),
            ],
          ),
        ),

        // Info Cards
        _buildCard(AppTranslations.get(code, 'warning'), warning, Colors.redAccent),
        _buildCard(AppTranslations.get(code, 'generic'), d['generic'], Colors.orangeAccent[700]!),
        _buildCard(AppTranslations.get(code, 'treats'), treats, Colors.teal),
        
        Row(
          children: [
            Expanded(child: _buildCard(AppTranslations.get(code, 'price'), "₹${d['jan_aushadhi_price']}", Colors.green[800]!)),
            const SizedBox(width: 10),
            Expanded(child: _buildCard(AppTranslations.get(code, 'type'), d['jan_aushadhi_available'] ? "Generic" : "Branded", Colors.purpleAccent)),
          ],
        ),
        
        const SizedBox(height: 30),
        
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: _primaryGreen,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.all(15),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 4,
          ),
          icon: const Icon(Icons.medical_services_outlined),
          label: Text(AppTranslations.get(code, 'show_similar'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          onPressed: () => _showSimilarMedicines(context),
        ),
        const SizedBox(height: 30),
      ],
    );
  }

  // --- WIDGET: Modern Info Card ---
  Widget _buildCard(String title, String content, Color accentColor) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            // Colored Accent Strip
            Container(
              width: 6,
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: const BorderRadius.only(topLeft: Radius.circular(12), bottomLeft: Radius.circular(12)),
              ),
            ),
            // Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info_outline, size: 16, color: accentColor),
                        const SizedBox(width: 8),
                        Text(
                          title, 
                          style: TextStyle(color: accentColor, fontWeight: FontWeight.bold, fontSize: 14)
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      content, 
                      style: TextStyle(color: Colors.grey[800], fontSize: 17, height: 1.3)
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}