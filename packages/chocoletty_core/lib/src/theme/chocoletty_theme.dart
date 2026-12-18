import 'package:flutter/material.dart';

class ChocolettyColors {
  static const Color cocoaDark = Color(0xFF2B1710);
  static const Color cocoaRich = Color(0xFF4B281B);
  static const Color milkCocoa = Color(0xFF7B4B34);
  static const Color caramelGold = Color(0xFFD2964B);
  static const Color goldHighlight = Color(0xFFF3D49C);
  static const Color creamCanvas = Color(0xFFFBF6F0);
  static const Color ivorySurface = Color(0xFFFFFFFF);
  static const Color warmSand = Color(0xFFF2E6D8);
  static const Color berrySeal = Color(0xFF9E3B4D);
  static const Color mintVerified = Color(0xFF2A7B5B);
  static const Color amberAlert = Color(0xFFC97822);
  static const Color mutedText = Color(0xFF6E574D);
}

class ChocolettyTheme {
  static ThemeData light({bool isAdmin = false}) {
    final seed = isAdmin ? ChocolettyColors.cocoaRich : ChocolettyColors.cocoaDark;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
      primary: ChocolettyColors.cocoaDark,
      onPrimary: Colors.white,
      secondary: ChocolettyColors.caramelGold,
      onSecondary: ChocolettyColors.cocoaDark,
      tertiary: ChocolettyColors.berrySeal,
      surface: ChocolettyColors.ivorySurface,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: ChocolettyColors.creamCanvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: ChocolettyColors.creamCanvas,
        foregroundColor: ChocolettyColors.cocoaDark,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: ChocolettyColors.cocoaDark,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: ChocolettyColors.ivorySurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFFE9DCCD)),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ChocolettyColors.ivorySurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE1D0BE)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE1D0BE)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: ChocolettyColors.cocoaRich,
            width: 1.6,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: ChocolettyColors.cocoaDark,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ChocolettyColors.cocoaDark,
          side: const BorderSide(color: Color(0xFFD6C0AA)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: ChocolettyColors.warmSand,
        selectedColor: ChocolettyColors.cocoaDark,
        labelStyle: const TextStyle(
          color: ChocolettyColors.cocoaDark,
          fontWeight: FontWeight.w500,
        ),
        secondaryLabelStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: ChocolettyColors.ivorySurface,
        indicatorColor: ChocolettyColors.goldHighlight.withValues(alpha: 0.65),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? ChocolettyColors.cocoaDark
                : ChocolettyColors.mutedText,
          );
        }),
      ),
    );
  }
}

String formatInr(num amount) {
  final rounded = amount.round();
  final raw = rounded.toString();
  if (raw.length <= 3) return '₹$raw';
  final lastThree = raw.substring(raw.length - 3);
  var rest = raw.substring(0, raw.length - 3);
  final buffer = StringBuffer();
  while (rest.length > 2) {
    buffer.write(',${rest.substring(rest.length - 2)}');
    rest = rest.substring(0, rest.length - 2);
  }
  final formattedPrefix = rest + buffer.toString();
  return '₹$formattedPrefix,$lastThree';
}

String formatShortDateTime(DateTime dt) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final h = dt.hour.toString().padLeft(2, '0');
  final m = dt.minute.toString().padLeft(2, '0');
  return '${dt.day} ${months[dt.month - 1]}, $h:$m';
}
