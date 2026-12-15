import 'package:flutter/material.dart';

/// Token warna K-WEED Job Order (dari desain HTML).
class AppColors {
  AppColors._();

  // Brand
  static const Color navy = Color(0xFF193A65); // navy-accent
  static const Color blue = Color(0xFF0A93D1); // primary / signal-blue
  static const Color blueHover = Color(0xFF0878AC);
  static const Color yellow = Color(0xFFFFC400); // safety-yellow
  static const Color yellowHover = Color(0xFFE6B000);

  // Netral
  static const Color ink = Color(0xFF141413);
  static const Color inkDark = Color(0xFF15191C);
  static const Color inkStrong = Color(0xFF31312B);
  static const Color inkMuted = Color(0xFF5F5E58);
  static const Color white = Color(0xFFFFFFFF);
  static const Color creamBg = Color(0xFFEFECE5);
  static const Color warmConcrete = Color(0xFFF3F0E8);
  static const Color outline = Color(0xFFDFDCD3);
  static const Color outlineStrong = Color(0xFFC9C6BF);
  static const Color surfaceContainer = Color(0xFFE5E2DA);

  // Status
  static const Color done = Color(0xFF0F7A4F);
  static const Color error = Color(0xFFBA1A1A);

  // Chip status (latar, teks)
  static const Color softYellow = Color(0xFFFFF4CC);
  static const Color softYellowInk = Color(0xFF6B4F00);
  static const Color softCyan = Color(0xFFDCF2FA);
  static const Color softCyanInk = Color(0xFF0A5E7E);
  static const Color softBlue = Color(0xFFDCEEFF);
  static const Color softBlueInk = Color(0xFF0C4A8A);
  static const Color softGreen = Color(0xFFDCF7E8);
  static const Color softGreenInk = Color(0xFF0E6B3E);
  static const Color softOrange = Color(0xFFFFE8D6);
  static const Color softOrangeInk = Color(0xFF8A3B00);
  static const Color softRed = Color(0xFFFDE2E2);
  static const Color softRedInk = Color(0xFF991B1B);
  static const Color softGray = Color(0xFFEAE8E1);
  static const Color softGrayInk = Color(0xFF4A4943);

  // Alias (dipakai splash & komponen lama)
  static const Color cream = outline;
  static const Color fieldFill = warmConcrete;
  static const Color fieldBorder = outline;
  static const Color textDark = ink;
  static const Color textMuted = inkMuted;
}