import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:portefeuille_electronique/core/network/api_exception.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
  });

  test('pin_invalid expose attempts_left', () {
    final e = ApiException.fromJson(
      <String, dynamic>{
        'code': 'pin_invalid',
        'detail': 'PIN incorrect.',
        'attempts_left': 2,
      },
      statusCode: 400,
    );
    expect(e.code, 'pin_invalid');
    expect(e.isPinInvalid, isTrue);
    expect(e.attemptsLeft, 2);
    expect(e.statusCode, 400);
    expect(e.message, contains('2 tentatives'));
  });

  test('account_locked expose locked_until', () {
    final e = ApiException.fromJson(
      <String, dynamic>{
        'code': 'account_locked',
        'detail': 'Compte verrouillé.',
        'locked_until': '2026-11-28T10:30:00Z',
      },
      statusCode: 423,
    );
    expect(e.isAccountLocked, isTrue);
    expect(e.lockedUntil, isNotNull);
    expect(e.lockedUntil!.toUtc(), DateTime.utc(2026, 11, 28, 10, 30));
    expect(e.message, contains('verrouillé'));
  });

  test('validation_error parse les erreurs par champ', () {
    final e = ApiException.fromJson(
      <String, dynamic>{
        'code': 'validation_error',
        'detail': 'Données invalides.',
        'errors': <String, dynamic>{
          'amount': <String>['Montant trop faible.'],
        },
      },
      statusCode: 400,
    );
    expect(e.errors['amount'], <String>['Montant trop faible.']);
    expect(e.errorFor('amount'), 'Montant trop faible.');
    expect(e.errorFor('autre'), isNull);
    expect(e.message, 'Montant trop faible.');
  });

  test('limit_exceeded expose limit', () {
    final e = ApiException.fromJson(
      <String, dynamic>{'code': 'limit_exceeded', 'detail': 'x', 'limit': '500000.00'},
      statusCode: 400,
    );
    expect(e.limit, 500000);
    expect(e.message, contains('plafond'));
  });

  test('insufficient_funds a un message clair', () {
    final e = ApiException.fromJson(
      <String, dynamic>{'code': 'insufficient_funds', 'detail': 'x'},
    );
    expect(e.message, contains('Solde insuffisant'));
  });

  test('fromDio : réponse HTTP d\'erreur', () {
    final options = RequestOptions(path: 'transactions/transfer');
    final dioError = DioException(
      requestOptions: options,
      type: DioExceptionType.badResponse,
      response: Response<dynamic>(
        requestOptions: options,
        statusCode: 404,
        data: <String, dynamic>{
          'code': 'recipient_not_found',
          'detail': 'Introuvable.',
        },
      ),
    );
    final e = ApiException.fromDio(dioError);
    expect(e.code, 'recipient_not_found');
    expect(e.statusCode, 404);
  });

  test('fromDio : erreur réseau', () {
    final dioError = DioException(
      requestOptions: RequestOptions(path: 'wallet'),
      type: DioExceptionType.connectionError,
    );
    final e = ApiException.fromDio(dioError);
    expect(e.isNetwork, isTrue);
  });

  test('fromDio : réponse non JSON', () {
    final options = RequestOptions(path: 'wallet');
    final e = ApiException.fromDio(DioException(
      requestOptions: options,
      type: DioExceptionType.badResponse,
      response: Response<dynamic>(
        requestOptions: options,
        statusCode: 500,
        data: '<html>oops</html>',
      ),
    ));
    expect(e.code, 'server_error');
    expect(e.statusCode, 500);
  });
}
