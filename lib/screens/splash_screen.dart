import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../main.dart'; // To access the global 'cameras' variable
import 'home_screen.dart';
import 'language_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    
    // 1. Setup Animation (Pulsing Effect)
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800), // Pulse speed
    )..repeat(reverse: true); // Make it breathe in and out

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    // 2. Start Initialization
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    // Artificial delay (min 2 seconds) to let user see the logo
    final minDelay = Future.delayed(const Duration(seconds: 2));
    
    // Real initialization logic
    final initTask = _performInit();

    // Wait for both to finish
    await Future.wait([minDelay, initTask]);

    if (!mounted) return;
    
    // 3. Navigate to next screen
    final prefs = await SharedPreferences.getInstance();
    final String? savedLang = prefs.getString('language_code');

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => savedLang != null ? const HomeScreen() : const LanguageScreen(),
      ),
    );
  }

  Future<void> _performInit() async {
    try {
      cameras = await availableCameras();
    } on CameraException catch (e) {
      print('Camera Error: $e');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Matches your logo background
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Animated Logo
            ScaleTransition(
              scale: _scaleAnimation,
              child: Container(
                width: 200,
                height: 200,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(color: Colors.black12, blurRadius: 20, spreadRadius: 5)
                  ]
                ),
                child: ClipOval(
                  child: Image.asset('assets/logo.jpg', fit: BoxFit.cover),
                ),
              ),
            ),
            const SizedBox(height: 30),
            // Loading Indicator
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.green), // Green for medical theme
            ),
            const SizedBox(height: 20),
            const Text(
              "Aushadi Setu",
              style: TextStyle(
                fontSize: 24, 
                fontWeight: FontWeight.bold, 
                color: Colors.green
              ),
            )
          ],
        ),
      ),
    );
  }
}