import 'package:flutter/material.dart';

class AppColors {
  // Backgrounds
  static const Color bgPrimary = Color(0xFF060A14);
  static const Color bgSecondary = Color(0xFF0D1321);
  static const Color bgCard = Color(0xFF111827);
  static const Color bgCardHover = Color(0xFF151D2E);

  // Borders
  static const Color borderPrimary = Color(0x0FFFFFFF);
  static const Color borderGlow = Color(0x2600E676);

  // Text
  static const Color textPrimary = Color(0xFFF0F4F8);
  static const Color textSecondary = Color(0xFF8899A6);
  static const Color textMuted = Color(0xFF4A5568);

  // Accents
  static const Color accentGreen = Color(0xFF00E676);
  static const Color accentGreenDim = Color(0x2600E676);
  static const Color accentCyan = Color(0xFF00BCD4);
  static const Color accentCyanDim = Color(0x2600BCD4);
  static const Color accentBlue = Color(0xFF29B6F6);
  static const Color accentYellow = Color(0xFFFFD740);
  static const Color accentRed = Color(0xFFFF5252);
  static const Color accentRedDim = Color(0x26FF5252);
  static const Color accentOrange = Color(0xFFFF9800);
  static const Color accentPurple = Color(0xFFB388FF);
}

class AppGradients {
  static const LinearGradient greenGradient = LinearGradient(
    colors: [AppColors.accentGreen, Color(0xFF00C853)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGlow = LinearGradient(
    colors: [Color(0x0800E676), Colors.transparent],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}

class AppShadows {
  static List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.3),
      blurRadius: 24,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> glowShadow = [
    BoxShadow(
      color: AppColors.accentGreen.withValues(alpha: 0.08),
      blurRadius: 30,
    ),
  ];
}
