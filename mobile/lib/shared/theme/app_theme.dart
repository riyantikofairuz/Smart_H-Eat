import 'package:flutter/material.dart';

class AppTheme {
  static const String fontSans = 'PlusJakartaSans';
  static const String fontDisplay = 'SpaceGrotesk';

  static const Color background = Color(0xFFF7F4EE);
  static const Color card = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFFBF9F5);
  static const Color surfaceRaised = Color(0xFFEFE9DF);

  static const Color hairline = Color(0x161F1B16);
  static const Color hairlineStrong = Color(0x261F1B16);

  static const Color textPrimary = Color(0xFF1F1B16);
  static const Color textSecondary = Color(0xFF5E554A);
  static const Color textMuted = Color(0xFF7B7266);

  static const Color accent = Color(0xFFAB2F00);
  static const Color accentSoft = Color(0xFFFFF2EB);
  static const Color accentHairline = Color(0x2EAB2F00);

  static const Color positive = Color(0xFF16A34A);
  static const Color positiveSoft = Color(0xFFF0FDF4);
  static const Color positiveHairline = Color(0x3316A34A);

  static const Color danger = Color(0xFFDC2626);
  static const Color dangerSoft = Color(0xFFFEF2F2);
  static const Color dangerHairline = Color(0x33DC2626);

  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x0A1F1B16),
      blurRadius: 8,
      offset: Offset(0, 2),
    ),
  ];

  static const List<BoxShadow> floatingShadow = [
    BoxShadow(
      color: Color(0x121F1B16),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];

  static TextStyle display({
    required double size,
    FontWeight weight = FontWeight.w600,
    Color color = textPrimary,
    double? height,
    double letterSpacing = 0,
    bool tabular = false,
  }) {
    List<FontFeature>? features;
    if (tabular) {
      features = tabularFigures;
    }

    return TextStyle(
      fontFamily: fontDisplay,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      fontFeatures: features,
    );
  }

  static TextStyle sans({
    required double size,
    FontWeight weight = FontWeight.w400,
    Color color = textPrimary,
    double? height,
    double letterSpacing = 0,
    bool tabular = false,
  }) {
    List<FontFeature>? features;
    if (tabular) {
      features = tabularFigures;
    }

    return TextStyle(
      fontFamily: fontSans,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      fontFeatures: features,
    );
  }

  static String formatRupiah(num amount) {
    final rounded = amount.round();
    final digits = rounded.abs().toString();
    final buffer = StringBuffer();
    int counter = 0;

    for (int i = digits.length - 1; i >= 0; i--) {
      buffer.write(digits[i]);
      counter++;
      if (counter % 3 == 0 && i > 0) {
        buffer.write('.');
      }
    }

    final formatted = buffer.toString().split('').reversed.join('');
    if (rounded < 0) {
      return '-Rp $formatted';
    }
    return 'Rp $formatted';
  }

  static ThemeData buildThemeData() {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: fontSans,
      scaffoldBackgroundColor: background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        primary: accent,
        surface: card,
        onSurface: textPrimary,
        brightness: Brightness.light,
      ),
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: card,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      dividerColor: hairline,
      dividerTheme: const DividerThemeData(
        color: hairline,
        thickness: 1,
      ),
      textTheme: base.textTheme.apply(
        fontFamily: fontSans,
        bodyColor: textPrimary,
        displayColor: textPrimary,
      ),
    );
  }
}

typedef CustomerTheme = AppTheme;
