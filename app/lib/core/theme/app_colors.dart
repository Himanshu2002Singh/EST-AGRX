import 'package:flutter/material.dart';

/// Centralized color palette derived from the application design reference.
class AppColors {
  AppColors._();

  // Primary Agri-Green Palette
  static const Color primaryGreen = Color(0xFF2E6F2B);
  static const Color primaryDarkGreen = Color(0xFF1B4D1A);
  static const Color primaryLightGreen = Color(0xFF4CAF50);
  static const Color accentMint = Color(0xFFEAF4E8);

  // Secondary / Ecosystem Accents (for upcoming Lending, Transport & Reports modules)
  static const Color financeBlue = Color(0xFF0B3C78);
  static const Color financeBrightBlue = Color(0xFF1565C0);

  // Backgrounds & Surfaces
  static const Color scaffoldBackground = Color(0xFFF5F8F4);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color inputFill = Color(0xFFFFFFFF);
  static const Color subtleGreenTint = Color(0xFFF0F6EE);

  // Borders & Dividers
  static const Color borderLight = Color(0xFFD5E0D4);
  static const Color divider = Color(0xFFE2EAE1);

  // Text Colors
  static const Color textPrimary = Color(0xFF1A2E1A);
  static const Color textSecondary = Color(0xFF5A6E59);
  static const Color textHint = Color(0xFF8C9C8B);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // Status Colors
  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFED6C02);
  static const Color error = Color(0xFFC62828);
  static const Color info = Color(0xFF0288D1);
}
