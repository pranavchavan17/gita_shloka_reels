import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ReelThemePalette {
  final String key;
  final Color startColor;
  final Color endColor;
  final Color accentGold;
  final Color surfaceTint;

  const ReelThemePalette({
    required this.key,
    required this.startColor,
    required this.endColor,
    this.accentGold = const Color(0xFFFBBF24),
    required this.surfaceTint,
  });

  LinearGradient get backgroundGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [startColor, endColor],
      );
}

class ReelThemes {
  ReelThemes._();

  static const Color goldAccent = Color(0xFFFBBF24);
  static const Color softGold = Color(0xFFFDE68A);
  static const Color darkSurface = Color(0xFF0B1120);

  static const Map<String, ReelThemePalette> _palettes = {
    'kurukshetra_dawn': ReelThemePalette(
      key: 'kurukshetra_dawn',
      startColor: Color(0xFF0F172A),
      endColor: Color(0xFF78350F),
      surfaceTint: Color(0xFF1E293B),
    ),
    'royal_crimson': ReelThemePalette(
      key: 'royal_crimson',
      startColor: Color(0xFF1E1B18),
      endColor: Color(0xFF7F1D1D),
      surfaceTint: Color(0xFF2C1A1A),
    ),
    'chariot_gold': ReelThemePalette(
      key: 'chariot_gold',
      startColor: Color(0xFF111827),
      endColor: Color(0xFF713F12),
      surfaceTint: Color(0xFF1F2421),
    ),
    'conch_thunder': ReelThemePalette(
      key: 'conch_thunder',
      startColor: Color(0xFF090D16),
      endColor: Color(0xFF134E4A),
      surfaceTint: Color(0xFF102A2E),
    ),
    'dharma_indigo': ReelThemePalette(
      key: 'dharma_indigo',
      startColor: Color(0xFF0B1120),
      endColor: Color(0xFF312E81),
      surfaceTint: Color(0xFF171C3A),
    ),
  };

  static ReelThemePalette fromKey(String themeKey) {
    return _palettes[themeKey] ?? _palettes['kurukshetra_dawn']!;
  }

  static TextStyle sanskritStyle({double fontSize = 22}) {
    return GoogleFonts.notoSerifDevanagari(
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      height: 1.6,
      color: goldAccent,
      letterSpacing: 0.2,
    );
  }

  static TextStyle bodyStyle(String lang, {double fontSize = 16, Color? color}) {
    final textColor = color ?? Colors.white.withValues(alpha: 0.94);
    if (lang == 'mr' || lang == 'hi') {
      return GoogleFonts.notoSansDevanagari(
        fontSize: fontSize,
        fontWeight: FontWeight.w400,
        height: 1.55,
        color: textColor,
      );
    }
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: FontWeight.w400,
      height: 1.5,
      color: textColor,
    );
  }

  static TextStyle uiTextStyle({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w600,
    Color color = Colors.white,
    double? height,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }

  static ThemeData buildAppTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkSurface,
      colorScheme: const ColorScheme.dark(
        primary: goldAccent,
        secondary: Color(0xFFF59E0B),
        surface: Color(0xFF111827),
        onPrimary: Color(0xFF0B1120),
        onSurface: Colors.white,
      ),
      textTheme: GoogleFonts.plusJakartaSansTextTheme(
        ThemeData.dark().textTheme,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}
