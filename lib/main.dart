import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'screens/splash_screen.dart';

// Global variable for cameras
List<CameraDescription> cameras = [];

void main() {
  // We don't await here anymore to show the UI instantly
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Aushadi Setu',
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.yellow,
        scaffoldBackgroundColor: Colors.black,
        useMaterial3: true,
      ),
      // Start with Splash Screen
      home: const SplashScreen(),
    );
  }
}