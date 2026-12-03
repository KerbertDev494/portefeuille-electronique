/// Validateurs de formulaires (messages en français).
class Validators {
  Validators._();

  static const int maxAmount = 100000000;

  static String? requiredField(String? value,
      {String message = 'Ce champ est obligatoire.'}) {
    if (value == null || value.trim().isEmpty) return message;
    return null;
  }

  /// E-mail ou numéro de téléphone.
  static String? identifier(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Saisissez votre e-mail ou votre numéro de téléphone.';
    if (v.contains('@')) {
      final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v);
      return ok ? null : 'Adresse e-mail invalide.';
    }
    final digits = v.replaceAll(RegExp(r'[\s.\-]'), '');
    final ok = RegExp(r'^\+?\d{9,15}$').hasMatch(digits);
    return ok ? null : 'Numéro de téléphone invalide (ex. +237677123456).';
  }

  static String? fullName(String? value) {
    final v = value?.trim() ?? '';
    if (v.length < 2) return 'Saisissez votre nom complet.';
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Saisissez un mot de passe.';
    if (v.length < 8) return 'Le mot de passe doit contenir au moins 8 caractères.';
    return null;
  }

  static String? phone(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Saisissez un numéro de téléphone.';
    final digits = v.replaceAll(RegExp(r'[\s.\-]'), '');
    if (!RegExp(r'^\+?\d{9,15}$').hasMatch(digits)) {
      return 'Numéro de téléphone invalide (ex. +237677123456).';
    }
    return null;
  }

  /// Convertit "12 500" ou "12500" en entier ; null si invalide.
  static int? parseAmount(String? value) {
    if (value == null) return null;
    final cleaned = value.replaceAll(RegExp(r'[\s  ]'), '');
    return int.tryParse(cleaned);
  }

  static String? amount(String? value) {
    final v = parseAmount(value);
    if (v == null) return 'Saisissez un montant valide.';
    if (v <= 0) return 'Le montant doit être supérieur à 0.';
    if (v > maxAmount) return 'Montant trop élevé.';
    return null;
  }
}
