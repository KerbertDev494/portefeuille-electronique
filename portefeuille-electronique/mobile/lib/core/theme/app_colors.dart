import 'package:flutter/material.dart';

/// Charte graphique du Portefeuille électronique.
class AppColors {
  AppColors._();

  static const Color emerald = Color(0xFF0F5C4D); // primaire
  static const Color forest = Color(0xFF0A3D34);
  static const Color mint = Color(0xFFDDF1EA);
  static const Color saffron = Color(0xFFF2A71B); // accent
  static const Color cream = Color(0xFFF7F4EC); // fond
  static const Color ink = Color(0xFF12201D); // texte
  static const Color mist = Color(0xFF566660); // texte secondaire (Brume)
  static const Color line = Color(0xFFE3DED1); // filets (Trait)

  // Statuts (texte / fond)
  static const Color successFg = Color(0xFF14704E);
  static const Color successBg = Color(0xFFDDF1EA);
  static const Color pendingFg = Color(0xFF7A4E00);
  static const Color pendingBg = Color(0xFFFDF0D2);
  static const Color failedFg = Color(0xFFA12A2A);
  static const Color failedBg = Color(0xFFFBE3E3);
  static const Color infoFg = Color(0xFF1F4E8C);
  static const Color infoBg = Color(0xFFE1ECFA);
}
