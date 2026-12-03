import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:portefeuille_electronique/core/utils/formatters.dart';

void main() {
  const nbsp = ' ';

  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
  });

  group('Formatters.fcfa', () {
    test('groupe les milliers avec des espaces insécables', () {
      expect(Formatters.fcfa(125500), '125${nbsp}500${nbsp}FCFA');
      expect(Formatters.fcfa(1000000), '1${nbsp}000${nbsp}000${nbsp}FCFA');
    });

    test('petits montants et zéro', () {
      expect(Formatters.fcfa(0), '0${nbsp}FCFA');
      expect(Formatters.fcfa(999), '999${nbsp}FCFA');
    });

    test('arrondit les décimales', () {
      expect(Formatters.fcfa(250.4), '250${nbsp}FCFA');
    });

    test('sans unité', () {
      expect(Formatters.fcfa(12000, withUnit: false), '12${nbsp}000');
    });

    test('montant signé', () {
      expect(Formatters.signedFcfa(20000, incoming: true), '+20${nbsp}000${nbsp}FCFA');
      expect(Formatters.signedFcfa(20000, incoming: false), '-20${nbsp}000${nbsp}FCFA');
    });
  });

  group('Formatters.parseDecimal', () {
    test('chaîne décimale de l\'API', () {
      expect(Formatters.parseDecimal('125500.00'), 125500.0);
    });
    test('nombre, null et invalide', () {
      expect(Formatters.parseDecimal(42), 42.0);
      expect(Formatters.parseDecimal(null), 0.0);
      expect(Formatters.parseDecimal('abc'), 0.0);
    });
  });

  group('Formatters noms et dates', () {
    test('prénom et initiales', () {
      expect(Formatters.firstName('Aïcha Mbarga'), 'Aïcha');
      expect(Formatters.initials('Aïcha Mbarga'), 'AM');
      expect(Formatters.initials(''), '?');
    });

    test('date API', () {
      expect(Formatters.apiDate(DateTime(2026, 11, 8)), '2026-11-08');
    });

    test('date et heure en français', () {
      final text = Formatters.dateTime(DateTime(2026, 11, 28, 9, 12));
      expect(text, contains('2026'));
      expect(text, contains('09:12'));
      expect(text, contains('nov'));
    });
  });
}
