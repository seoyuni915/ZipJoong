import 'package:flutter/material.dart';

import 'screens/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ZipJoongApp());
}

class ZipJoongApp extends StatelessWidget {
  const ZipJoongApp({super.key});

  @override
  Widget build(BuildContext context) {
    const inkBlack = Color(0xFF111111);
    const warmCanvas = Color(0xFFFAF8F4);
    const warmBeige = Color(0xFFF3EEE3);
    const accentOrange = Color(0xFFD9541E);
    const borderBeige = Color(0xFFE5DDD0);

    return MaterialApp(
      title: '집중 (ZipJoong)',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: warmCanvas,
        colorScheme: ColorScheme.fromSeed(
          seedColor: inkBlack,
          primary: inkBlack,
          secondary: accentOrange,
          surface: Colors.white,
          surfaceContainerHighest: warmBeige,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: warmCanvas,
          foregroundColor: inkBlack,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFF5F2EB),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: borderBeige),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: borderBeige),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: inkBlack, width: 1.5),
          ),
          labelStyle: TextStyle(color: Colors.grey.shade700, fontSize: 13.5),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: const Color(0xFFF5F2EB),
          selectedColor: inkBlack,
          labelStyle: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: inkBlack,
          ),
          secondaryLabelStyle: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
          checkmarkColor: Colors.white,
          side: const BorderSide(color: borderBeige),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            elevation: 0,
            backgroundColor: inkBlack,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: inkBlack,
            side: const BorderSide(color: Color(0xFFD7CFC2)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: inkBlack,
          contentTextStyle: const TextStyle(
            color: Colors.white,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
