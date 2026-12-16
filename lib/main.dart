import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:musai/config.dart';
import 'package:musai/museum_list_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    anonKey: AppConfig.supabaseAnonKey,
  );

  runApp(const MusAiApp());
}

class MusAiApp extends StatelessWidget {
  const MusAiApp({super.key});

  static const Color backgroundSand = Color(0xFFF5EFE8);
  static const Color headerTan = Color(0xFFDFCEBC);
  static const Color cardCream = Color(0xFFFBF8F4);
  static const Color primaryBrown = Color(0xFF7D5A44);
  static const Color lightBrownChip = Color(0xFFE8D8C6);
  static const Color darkBrownText = Color(0xFF2E1F18);
  static const Color mutedBrownText = Color(0xFF6B5649);
  static const Color borderTan = Color(0xFFD9C5B0);

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryBrown,
      primary: primaryBrown,
      onPrimary: Colors.white,
      secondary: const Color(0xFFA07C5B),
      primaryContainer: lightBrownChip,
      onPrimaryContainer: darkBrownText,
      surface: cardCream,
      onSurface: darkBrownText,
    );

    return MaterialApp(
      title: 'MusAI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: backgroundSand,

        appBarTheme: const AppBarTheme(
          backgroundColor: headerTan,
          foregroundColor: darkBrownText,
          elevation: 0,
          scrolledUnderElevation: 1,
          surfaceTintColor: Colors.transparent,
          shape: Border(
            bottom: BorderSide(
              color: borderTan,
              width: 1,
            ),
          ),
          titleTextStyle: TextStyle(
            color: darkBrownText,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),

        cardTheme: CardThemeData(
          color: cardCream,
          elevation: 1,
          shadowColor: const Color(0x225A3E2B),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(
              color: borderTan,
              width: 0.9,
            ),
          ),
        ),

        chipTheme: ChipThemeData(
          backgroundColor: lightBrownChip,
          labelStyle: const TextStyle(
            color: darkBrownText,
            fontWeight: FontWeight.w600,
            fontSize: 12.5,
          ),
          side: const BorderSide(
            color: borderTan,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),

        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: cardCream,
          labelStyle: const TextStyle(
            color: mutedBrownText,
          ),
          hintStyle: const TextStyle(
            color: mutedBrownText,
          ),
          prefixIconColor: primaryBrown,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: borderTan,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: borderTan,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: primaryBrown,
              width: 1.6,
            ),
          ),
        ),

        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryBrown,
            foregroundColor: Colors.white,
            elevation: 1,
            padding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 12,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),

        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: primaryBrown,
            backgroundColor: cardCream,
            side: const BorderSide(
              color: primaryBrown,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),

        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: primaryBrown,
          ),
        ),

        floatingActionButtonTheme:
        const FloatingActionButtonThemeData(
          backgroundColor: primaryBrown,
          foregroundColor: Colors.white,
        ),

        dialogTheme: DialogThemeData(
          backgroundColor: cardCream,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(
              color: borderTan,
            ),
          ),
        ),

        dividerTheme: const DividerThemeData(
          color: borderTan,
          thickness: 1,
        ),

        snackBarTheme: SnackBarThemeData(
          backgroundColor: const Color(0xFF4A3427),
          contentTextStyle: const TextStyle(
            color: Colors.white,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      ),

      home: const MuseumListScreen(),
    );
  }
}