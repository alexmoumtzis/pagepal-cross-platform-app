import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'theme/pagepal_colors.dart'; // <-- adjust path if needed

void main() {
  runApp(const PagePalApp());
}

class PagePalApp extends StatelessWidget {
  const PagePalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PagePal',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(),
      home: const HomeScreen(),
    );
  }

  ThemeData _buildTheme() {
    const background = Color(0xFF121212);

    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,

      fontFamily: 'Inter',

      // Global font + text styling
      textTheme: const TextTheme(
        titleLarge: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        titleMedium: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        bodyMedium: TextStyle(fontSize: 14),
      ),

      // Default style for cards / containers
      cardTheme: CardThemeData(
        color: Colors.white.withValues(alpha: 0.10),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),

      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          foregroundColor:
          WidgetStateProperty.all(PagePalColors.accent),
          overlayColor: WidgetStateProperty.all(
            PagePalColors.accent.withValues(alpha: 0.5),
          ),
          padding: WidgetStateProperty.all(const EdgeInsets.all(10)),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          backgroundColor:
          WidgetStateProperty.all(PagePalColors.accent),
          foregroundColor:
          WidgetStateProperty.all(Colors.black),
          padding: WidgetStateProperty.all(
            const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
          ),
          overlayColor: WidgetStateProperty.all(
            PagePalColors.accent.withValues(alpha: 0.3),
          ),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
          ),
        ),
      ),

      useMaterial3: true,
    );
  }
}
