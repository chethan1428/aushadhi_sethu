import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:flutter/services.dart';
import '../services/ai_search_service.dart';
import '../services/medicine_service.dart';
import '../models/medicine_model.dart';
import '../main.dart'; 
import 'result_screen.dart';

class ScanScreen extends StatefulWidget {
  final String langCode;
  const ScanScreen({super.key, required this.langCode});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  late CameraController _cameraController;
  late TextRecognizer _textRecognizer;
  bool _isScanning = false;
  
  final MedicineService _medService = MedicineService();
  final AISearchService _aiService = AISearchService();

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    _cameraController = CameraController(cameras.first, ResolutionPreset.high, enableAudio: false);
    await _cameraController.initialize();
    _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
    await _aiService.initialize();
    if (mounted) setState(() {});
  }

  Future<void> _scanMedicine() async {
    if (_isScanning) return;
    setState(() => _isScanning = true);
    
    try {
      final image = await _cameraController.takePicture();
      final inputImage = InputImage.fromFilePath(image.path);
      final recognizedText = await _textRecognizer.processImage(inputImage);
      String rawText = recognizedText.text;

      // 1. Check Doctor's Prescription
      MedicineModel? activeMed = await _medService.findActiveMatch(rawText);
      if (activeMed != null) {
        HapticFeedback.heavyImpact();
        if(!mounted) return;
        Navigator.push(context, MaterialPageRoute(builder: (_) => ResultScreen(langCode: widget.langCode, doctorMedicine: activeMed)));
        return;
      }

      // 2. Check Database
      Map<String, dynamic>? datasetMed = await _aiService.predictMedicine(rawText);
      if (datasetMed != null) {
        HapticFeedback.heavyImpact();
        if(!mounted) return;
        Navigator.push(context, MaterialPageRoute(builder: (_) => ResultScreen(langCode: widget.langCode, databaseMedicine: datasetMed)));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("No match found.")));
      }
    } catch (e) {
      print("Error: $e");
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_cameraController.value.isInitialized) return const Center(child: CircularProgressIndicator());
    return Scaffold(
      body: Stack(
        children: [
          SizedBox.expand(child: CameraPreview(_cameraController)),
          Positioned(
            bottom: 30, left: 0, right: 0,
            child: Center(
              child: FloatingActionButton.large(
                onPressed: _scanMedicine,
                child: _isScanning ? const CircularProgressIndicator(color: Colors.black) : const Icon(Icons.camera_alt),
              ),
            ),
          )
        ],
      ),
    );
  }
}