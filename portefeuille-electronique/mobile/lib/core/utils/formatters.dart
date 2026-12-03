import 'package:intl/intl.dart';

/// Formatage des montants (FCFA), dates (fr_FR) et noms.
///
/// Les dates nécessitent `initializeDateFormatting('fr_FR')` (fait dans main).
class Formatters {
  Formatters._();

  /// Espace insécable.
  static const String nbsp = ' ';
  static const String currencyLabel = 'FCFA';

  /// Groupe les milliers avec des espaces insécables : 125500 -> "125 500".
  static String groupDigits(int value) {
    final negative = value < 0;
    final digits = value.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write(nbsp);
      }
      buffer.write(digits[i]);
    }
    return negative ? '-$buffer' : buffer.toString();
  }

  /// "125 500 FCFA" (espaces insécables). Arrondi à l'entier.
  static String fcfa(num value, {bool withUnit = true}) {
    final grouped = groupDigits(value.round());
    return withUnit ? '$grouped$nbsp$currencyLabel' : grouped;
  }

  /// "+20 000 FCFA" ou "-20 000 FCFA" selon le sens de l'opération.
  static String signedFcfa(num value, {required bool incoming}) {
    final sign = incoming ? '+' : '-';
    return '$sign${fcfa(value.abs())}';
  }

  /// Montant masqué (bouton œil).
  static String maskedFcfa() => '••••••$nbsp$currencyLabel';

  /// Convertit une valeur décimale de l'API ("125500.00" ou nombre) en double.
  static double parseDecimal(Object? value) {
    if (value == null) return 0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().trim()) ?? 0;
  }

  /// "28 nov. 2026 à 09:12" (heure locale).
  static String dateTime(DateTime value) {
    return DateFormat("d MMM yyyy 'à' HH:mm", 'fr_FR').format(value.toLocal());
  }

  /// "28 nov. 2026".
  static String date(DateTime value) {
    return DateFormat('d MMM yyyy', 'fr_FR').format(value.toLocal());
  }

  /// "2026-11-28" pour les paramètres d'API.
  static String apiDate(DateTime value) {
    return DateFormat('yyyy-MM-dd').format(value);
  }

  /// Premier mot du nom complet.
  static String firstName(String fullName) {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.isEmpty ? '' : parts.first;
  }

  /// Initiales (2 lettres max) pour l'avatar.
  static String initials(String fullName) {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }
}
