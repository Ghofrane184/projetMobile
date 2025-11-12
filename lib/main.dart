import 'package:flutter/material.dart';
import 'screens/setup_profile_page.dart'; // adjust path if necessary

void main() {
  runApp(const SmartFitApp());
}

class SmartFitApp extends StatelessWidget {
  const SmartFitApp({super.key});

  @override
  Widget build(BuildContext context) {
    // 🎨 Palette : richer lilac + pastel blue
    const Color lilac = Color(0xFFB497E7);     // richer lilac
    const Color lilacAccent = Color(0xFFD0B3FF);
    const Color softBlue = Color(0xFF8AB6F9);  // pastel blue
    const Color lightBackground = Color(0xFFF4F3FF);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SmartFit',
      theme: ThemeData(
        useMaterial3: true,

        // Color scheme (Material 3)
        colorScheme: ColorScheme.fromSeed(
          seedColor: lilac,
          primary: lilac,
          secondary: softBlue,
          background: lightBackground,
          brightness: Brightness.light,
        ),

        scaffoldBackgroundColor: lightBackground,

        appBarTheme: AppBarTheme(
          backgroundColor: lilac,
          foregroundColor: Colors.white,
          elevation: 3,
          centerTitle: true,
          titleTextStyle: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),

        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: lilac,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),

        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: lilac,
            side: BorderSide(color: lilac.withOpacity(0.9)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),

        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: lilac.withOpacity(0.6)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: lilac, width: 2),
          ),
          labelStyle: TextStyle(color: lilac.withOpacity(0.9)),
          floatingLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
        ),

        // Use CardThemeData (Material 3)
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 4,
          margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),

        // Use DialogThemeData (Material 3)
        dialogTheme: DialogThemeData(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 8,
          titleTextStyle: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
          contentTextStyle: const TextStyle(color: Colors.black54),
        ),

        snackBarTheme: SnackBarThemeData(
          backgroundColor: lilacAccent,
          contentTextStyle: const TextStyle(color: Colors.black87),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      home: const SetupProfilePage(),
    );
  }
}
