import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:uuid/uuid.dart';
import '../models/medicine_model.dart';
import '../services/medicine_service.dart';
import '../services/ai_search_service.dart';
import '../utils/translations.dart';

class DoctorEntryScreen extends StatefulWidget {
  final String langCode;
  const DoctorEntryScreen({super.key, required this.langCode});

  @override
  State<DoctorEntryScreen> createState() => _DoctorEntryScreenState();
}

class _DoctorEntryScreenState extends State<DoctorEntryScreen> {
  final MedicineService _medicineService = MedicineService();
  final AISearchService _aiService = AISearchService();
  final FlutterTts _flutterTts = FlutterTts();

  // Controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _dosageController = TextEditingController();
  final TextEditingController _daysController = TextEditingController();
  
  final TextEditingController _genericController = TextEditingController();
  final TextEditingController _warningController = TextEditingController();
  final TextEditingController _treatsController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();

  bool _morning = false;
  bool _afternoon = false;
  bool _evening = false;
  bool _isDatasetMatch = false; 

  // THEME COLORS
  final Color _primaryGreen = const Color(0xFF2E7D32); 
  final Color _bgWhite = const Color(0xFFF5F9F6);      

  @override
  void initState() {
    super.initState();
    _aiService.initialize();
  }

  Future<void> _speakInstructions() async {
    await _flutterTts.setLanguage(widget.langCode);
    await _flutterTts.speak(AppTranslations.get(widget.langCode, 'doc_instruction'));
  }

  void _onSuggestionSelected(Map<String, dynamic> med) {
    setState(() {
      _nameController.text = med['name'];
      _isDatasetMatch = true; 
      _genericController.text = med['generic'] ?? "";
      _warningController.text = med['warning'] ?? "";
      _priceController.text = med['jan_aushadhi_price']?.toString() ?? "";
      _treatsController.text = (med['treats'] as List).join(", ");
    });
    // Hide keyboard
    FocusScope.of(context).unfocus();
  }

  void _savePrescription() async {
    if (_nameController.text.isEmpty || _daysController.text.isEmpty) {
       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please fill required fields"), backgroundColor: Colors.red));
       return;
    }

    List<String> timings = [];
    if (_morning) timings.add(AppTranslations.get(widget.langCode, 'morn'));
    if (_afternoon) timings.add(AppTranslations.get(widget.langCode, 'aft'));
    if (_evening) timings.add(AppTranslations.get(widget.langCode, 'eve'));

    List<String>? treatsList;
    if (_treatsController.text.isNotEmpty) {
      treatsList = _treatsController.text.split(',').map((e) => e.trim()).toList();
    }

    MedicineModel newMed = MedicineModel(
      id: const Uuid().v4(),
      name: _nameController.text,
      dosage: _dosageController.text,
      timings: timings,
      durationDays: int.parse(_daysController.text),
      startDate: DateTime.now(),
      isActive: true,
      generic: _genericController.text.isNotEmpty ? _genericController.text : null,
      warning: _warningController.text.isNotEmpty ? _warningController.text : null,
      price: double.tryParse(_priceController.text),
      treats: treatsList,
    );

    await _medicineService.addMedicine(newMed);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppTranslations.get(widget.langCode, 'save_toast')),
          backgroundColor: _primaryGreen,
        )
      );
      Navigator.pop(context);
    }
  }

  // Helper for Input Decoration
  InputDecoration _buildInputDecor(String label, {IconData? icon}) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.grey[700]),
      filled: true,
      fillColor: Colors.white,
      suffixIcon: icon != null ? Icon(icon, color: _primaryGreen) : null,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: _primaryGreen, width: 2),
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
        title: Text(AppTranslations.get(code, 'doc_title'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.white,
        foregroundColor: Colors.grey[800],
        elevation: 4,
        onPressed: _speakInstructions,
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

          // --- 2. FORM CONTENT ---
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  
                  // --- SECTION: MEDICINE NAME ---
                  Text(AppTranslations.get(code, 'name'), style: TextStyle(color: _primaryGreen, fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 8),
                  
                  Autocomplete<Map<String, dynamic>>(
                    optionsBuilder: (TextEditingValue textEditingValue) {
                      if (textEditingValue.text.length < 2) return const Iterable.empty();
                      if (_isDatasetMatch && textEditingValue.text != _nameController.text) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            setState(() => _isDatasetMatch = false);
                          });
                      }
                      return _aiService.getSuggestions(textEditingValue.text);
                    },
                    displayStringForOption: (option) => option['name'],
                    onSelected: _onSuggestionSelected,
                    fieldViewBuilder: (context, controller, focusNode, onEditingComplete) {
                      _nameController.text = controller.text; 
                      return TextField(
                        controller: controller,
                        focusNode: focusNode,
                        onEditingComplete: onEditingComplete,
                        onChanged: (val) {
                            _nameController.text = val;
                            if(_isDatasetMatch) setState(() => _isDatasetMatch = false);
                        },
                        style: const TextStyle(color: Colors.black87),
                        decoration: _buildInputDecor(AppTranslations.get(code, 'med_name_hint'), icon: Icons.search),
                      );
                    },
                  ),

                  const SizedBox(height: 20),

                  // --- SECTION: DOSAGE & DAYS ---
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _dosageController,
                          keyboardType: TextInputType.number,
                          style: const TextStyle(color: Colors.black87),
                          decoration: _buildInputDecor(AppTranslations.get(code, 'dosage_qty')),
                        ),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: TextField(
                          controller: _daysController,
                          keyboardType: TextInputType.number,
                          style: const TextStyle(color: Colors.black87),
                          decoration: _buildInputDecor(AppTranslations.get(code, 'days')),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 25),

                  // --- SECTION: TIMINGS ---
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[300]!),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 5, offset: const Offset(0, 3))]
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 5),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(left: 10, bottom: 5),
                          child: Text(AppTranslations.get(code, 'timings'), style: TextStyle(color: Colors.grey[700], fontWeight: FontWeight.bold)),
                        ),
                        Row(
                          children: [
                            Expanded(child: _buildCheckbox(AppTranslations.get(code, 'morn'), _morning, (v) => setState(() => _morning = v!))),
                            Expanded(child: _buildCheckbox(AppTranslations.get(code, 'aft'), _afternoon, (v) => setState(() => _afternoon = v!))),
                            Expanded(child: _buildCheckbox(AppTranslations.get(code, 'eve'), _evening, (v) => setState(() => _evening = v!))),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 25),

                  // --- SECTION: ADDITIONAL INFO OR SUCCESS ---
                  if (!_isDatasetMatch) ...[
                    Text(
                      AppTranslations.get(code, 'additional_info'), 
                      style: TextStyle(color: Colors.orange[800], fontWeight: FontWeight.bold, fontSize: 16)
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: Colors.orange.withOpacity(0.3)),
                      ),
                      child: Column(
                        children: [
                          TextField(controller: _genericController, decoration: _buildInputDecor(AppTranslations.get(code, 'generic'))),
                          const SizedBox(height: 10),
                          TextField(controller: _treatsController, decoration: _buildInputDecor(AppTranslations.get(code, 'used_for_hint'))),
                          const SizedBox(height: 10),
                          TextField(controller: _warningController, decoration: _buildInputDecor(AppTranslations.get(code, 'warning_hint'))),
                          const SizedBox(height: 10),
                          TextField(controller: _priceController, keyboardType: TextInputType.number, decoration: _buildInputDecor(AppTranslations.get(code, 'approx_price_hint'))),
                        ],
                      ),
                    ),
                  ] else ...[
                      // Success Banner
                      Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: _primaryGreen.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _primaryGreen.withOpacity(0.3)),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.check_circle, color: _primaryGreen, size: 28),
                            const SizedBox(width: 15),
                            Expanded(
                              child: Text(
                                AppTranslations.get(code, 'auto_attach_success'),
                                style: TextStyle(color: _primaryGreen, fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                      )
                  ],

                  const SizedBox(height: 40),

                  // --- SAVE BUTTON ---
                  SizedBox(
                    height: 55,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryGreen,
                        foregroundColor: Colors.white,
                        elevation: 5,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                      onPressed: _savePrescription, 
                      child: Text(
                        AppTranslations.get(code, 'save_btn'), 
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)
                      )
                    ),
                  ),
                  const SizedBox(height: 80), // Bottom padding
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckbox(String title, bool val, Function(bool?) onChanged) {
    return Column(
      children: [
        Checkbox(
          value: val, 
          onChanged: onChanged,
          activeColor: _primaryGreen,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
        Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      ],
    );
  }
}