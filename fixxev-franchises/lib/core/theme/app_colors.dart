import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Branding Colors (Primary Blue & Secondary Green Style)
  static const Color primaryBlue = Color(0xFF4A84F1); // #4a84f1 - Main Blue
  static const Color secondaryGreen = Color(
    0xFF3DBB7B,
  ); // #3dbb7b - Fresh Green
  static const Color cleanWhite = Color(0xFFFFFFFF);
  static const Color lightGrey = Color(0xFFF7F9FC);
  static const Color darkText = Color(0xFF1A1A1A);

  // Legacy Aliases (mapped to new theme)
  static const Color primaryNavy = primaryBlue;
  static const Color accentBlue = primaryBlue;
  static const Color accentTeal = secondaryGreen;
  static const Color accentRed = primaryBlue;

  // Primary brand accents
  static const Color primary = primaryBlue;
  static const Color secondary = secondaryGreen;

  // Aliases for compatibility
  static const Color electricBlue = primaryBlue;
  static const Color vibrantBlue = primaryBlue;

  // Backgrounds
  static const Color white = cleanWhite;
  static const Color backgroundLight = lightGrey;
  static const Color backgroundDark =
      cleanWhite; // Remove dark backgrounds, make them white
  static const Color navDark = primaryBlue; // Navbar becomes Blue
  static const Color cardDark = cleanWhite; // Cards become white

  // Text Colors
  static const Color textDark = darkText;
  static const Color textLight = cleanWhite;
  static const Color textGrey = Color(0xFF777777);
  static const Color textMuted = Color(0xFF999999);

  // Decorative
  static const Color shadowColor = Color(0x1A000000); // Lighter shadow
  static const Color lightMint = Color(0xFFE3F2FD); // Light Blue (was mint)

  // Additional colors
  static const Color primaryDark = primaryBlue;

  // Gradients - Updated to Blue/Green
  static const LinearGradient redGradient = LinearGradient(
    colors: [primaryBlue, Color(0xFF6E9FFF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient brandGradient = LinearGradient(
    colors: [primaryBlue, Color(0xFF6E9FFF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient tealGradient = LinearGradient(
    colors: [secondaryGreen, Color(0xFF25A04A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient blueGradient = LinearGradient(
    colors: [primaryBlue, Color(0xFF6E9FFF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static Color fromHex(String? hexString, Color fallback) {
    if (hexString == null || hexString.isEmpty) return fallback;

    String hex = hexString.replaceAll('#', '');
    if (hex.startsWith('0x')) hex = hex.substring(2);

    try {
      if (hex.length == 6) {
        return Color(int.parse('FF$hex', radix: 16));
      } else if (hex.length == 8) {
        return Color(int.parse(hex, radix: 16));
      }
    } catch (e) {
      debugPrint('Error parsing color $hexString: $e');
    }
    return fallback;
  }
}
