import 'package:google_generative_ai/google_generative_ai.dart';

class GeminiService {
  // ⚠️ YOUR KEY
  static const String _apiKey = 'AIzaSyCtuHIOtLcfk7G9RIJy9KiSQnghJxa5NiE'; 

  late final GenerativeModel _model;

  GeminiService() {
    // We use 'gemini-1.5-flash-latest' to ensure we hit the valid endpoint
    // If this fails, change it to 'gemini-pro'
    _model = GenerativeModel(
      model: 'gemini-1.5-flash', /////////////////////
      apiKey: _apiKey,
    );
  }

  Future<String?> getFriendlyExplanation(String medName, String generic, String treats) async {
    try {
      print("🌐 Connecting to Gemini...");
      final prompt = '''
      You are a helpful pharmacist for the elderly.
      Medicine: "$medName" (Contains: $generic).
      Uses: $treats.
      
      1. Simple usage explanation (1 sentence).
      2. Is it Generic or Branded?
      3. Estimated price in India?
      
      Keep the tone kind and simple. Max 50 words.
      ''';

      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);

      print("✅ Gemini Success: ${response.text}");
      return response.text;
    } catch (e) {
      print("❌ Gemini Error: $e");
      // If Flash fails, return null so the app just shows offline data
      return null; 
    }
  }
}