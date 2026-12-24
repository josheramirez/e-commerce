import 'package:flutter/material.dart';

class UColors{

  UColors._();

  // Inicio header gradient: red to amber
  static const Color headerRed = Color(0xFFD80404);
  static const Color secondary = Color(0xFFFDB81A);

  // Main color: between the two header colors, closer to the red
  static const Color primary = Color(0xFFDE1F07);
  // Darker tone of the main color, for small text on a white background
  static const Color primaryDark = Color(0xFFC01E05);

  // Text colors
  static const Color textPrimary = Color(0xFF333333);
  static const Color textSecondary = Color(0xFF6C757D);
  static const Color textWhite = Colors.white;

  // Background colors
  static const Color light = Color(0xFFF6F6F6);
  static const Color dark = Color(0xFF272727);

  // Button colors
  static const Color buttonPrimary = primary;
  static const Color buttonDisabled = Color(0xFFC4C4C4);

  // Border colors
  static const Color borderPrimary = Color(0xFFD9D9D9);
  static const Color borderSecondary = Color(0xFFE6E6E6);

  // Error and validation colors
  static const Color error = Color(0xFFD32F2F);
  static const Color success = Color(0xFF388E3C);
  static const Color warning = Color(0xFFF57C00);
  static const Color info = Color(0xFF1976D2);

  static const Color yellow = secondary;

  // Neutral Shades
  static const Color black = Color(0xFF232323);
  static const Color darkerGrey = Color(0xFF4F4F4F);
  static const Color darkGrey = Color(0xFF939393);
  static const Color grey = Color(0xFFE0E0E0);
  static const Color lightGrey = Color(0xFFF9F9F9);
  static const Color white = Color(0xFFFFFFFF);
}