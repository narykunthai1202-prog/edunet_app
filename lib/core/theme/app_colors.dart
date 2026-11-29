import 'package:flutter/material.dart';

/// The official EduNest design system color palette for Build Bright University.
/// Core palette: Navy Blue, Light Blue, White, and Dark Slate.
class AppColors {
  AppColors._();

  // Primary & Secondary Brand Colors
  static const Color navyBlue = Color(
    0xFF153D70,
  ); // #153D70 - Primary color, buttons, active nav, icons
  static const Color lightBlue = Color(
    0xFFEAF2FA,
  ); // #EAF2FA - Cards, secondary surfaces, selected sections
  static const Color white = Color(
    0xFFFFFFFF,
  ); // #FFFFFF - Main background and card surfaces
  static const Color darkSlate = Color(
    0xFF263747,
  ); // #263747 - Headings, primary text, important labels

  // Semantic Aliases
  static const Color primary = navyBlue;
  static const Color primaryLight = Color(0xFF2A5994);
  static const Color primaryDark = Color(0xFF0D284C);
  static const Color secondary = lightBlue;
  static const Color accent = navyBlue;

  // Background & Surface
  static const Color background = white;
  static const Color surface = white;
  static const Color surfaceLight = lightBlue;
  static const Color card = lightBlue;
  static const Color cardSubtle = lightBlue;

  // Text Colors
  static const Color textPrimary = darkSlate;
  static const Color textSecondary = Color(0xFF5E7184); // Muted slate
  static const Color textMuted = Color(0xFF889BB0);
  static const Color textLight = white;

  // Borders & Dividers
  static const Color divider = Color(0xFFDCE7F2);
  static const Color border = Color(0xFFD0DFEE);
  static const Color borderFocused = navyBlue;

  // Status & Feedback
  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFED6C02);
  static const Color error = Color(0xFFD32F2F);
  static const Color info = Color(0xFF0288D1);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF153D70), Color(0xFF1E5194)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient blushGradient = LinearGradient(
    colors: [white, Color(0xFFF0F6FC)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [white, lightBlue],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkCardGradient = LinearGradient(
    colors: [darkCard, darkSurface],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Dark Mode Palette
  static const Color darkBackground = Color(0xFF17222E);
  static const Color darkSurface = Color(0xFF202D39);
  static const Color darkCard = Color(0xFF293846);
  static const Color darkCardSubtle = Color(0xFF334555);
  static const Color darkTextPrimary = Color(0xFFD1D8E0);
  static const Color darkTextSecondary = Color(0xFFAAB6C2);
  static const Color darkDivider = Color(0xFF3C4B59);
  static const Color darkBorder = Color(0xFF4A5B6A);
  static const Color darkPrimary = Color(0xFF3B7AC4);
  static const Color darkPrimaryLight = Color(0xFF5B99E3);
}
