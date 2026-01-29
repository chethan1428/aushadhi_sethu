import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'home_screen.dart';

class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  Future<void> _selectLanguage(BuildContext context, String code) async {
    // 1. Save selection
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language_code', code);

    // 2. Navigate to Home (Remove back button)
    if (context.mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Select Language / भाषा चुनें")),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.language, size: 80, color: Colors.yellowAccent),
            const SizedBox(height: 40),
            _buildLangButton(context, "English", "en-IN"),
            _buildLangButton(context, "हिंदी (Hindi)", "hi-IN"),
            _buildLangButton(context, "ಕನ್ನಡ (Kannada)", "kn-IN"),
            _buildLangButton(context, "தமிழ் (Tamil)", "ta-IN"),
          ],
        ),
      ),
    );
  }

  Widget _buildLangButton(BuildContext context, String label, String code) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.all(20),
          backgroundColor: Colors.grey[900],
          foregroundColor: Colors.white,
          side: const BorderSide(color: Colors.yellowAccent),
        ),
        onPressed: () => _selectLanguage(context, code),
        child: Text(label, style: const TextStyle(fontSize: 20)),
      ),
    );
  }
}