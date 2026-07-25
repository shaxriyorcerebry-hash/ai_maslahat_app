import 'package:flutter/material.dart';

/// Core brand colours, taken from the kiosk design.
class AppColors {
  const AppColors._();

  static const Color primary = Color(0xFF2563EB);

  /// Dark backdrop of the advisor screen.
  static const List<Color> aiGradient = [
    Color(0xFF0D2451),
    Color(0xFF0A1B3D),
    Color(0xFF071530),
  ];

  static const Color textBright = Color(0xFFEAF2FB);
  static const Color textSoft = Color(0xFFCFE0F5);
  static const Color textMuted = Color(0xFF9FBEE3);
  static const Color textDim = Color(0xFF8FB0D8);
}
