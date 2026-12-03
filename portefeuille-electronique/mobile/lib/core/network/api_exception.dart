import 'package:dio/dio.dart';

import '../utils/formatters.dart';

/// Erreur d'API normalisée.
/// Format serveur : {"code", "detail", "errors": {champ: [msg]}, ...extras}.
class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.detail,
    this.statusCode,
    this.errors = const <String, List<String>>{},
    this.attemptsLeft,
    this.lockedUntil,
    this.limit,
    this.extras = const <String, dynamic>{},
  });

  static const String networkCode = 'network_error';

  final String code;
  final String detail;
  final int? statusCode;
  final Map<String, List<String>> errors;

  /// Pour `pin_invalid`.
  final int? attemptsLeft;

  /// Pour `account_locked`.
  final DateTime? lockedUntil;

  /// Pour `limit_exceeded`.
  final num? limit;
  final Map<String, dynamic> extras;

  /// Erreur réseau (pas de réponse du serveur).
  factory ApiException.network() => const ApiException(
        code: networkCode,
        detail:
            'Impossible de joindre le serveur. Vérifiez votre connexion et réessayez.',
      );

  factory ApiException.fromJson(Map<String, dynamic> json, {int? statusCode}) {
    final errors = <String, List<String>>{};
    final rawErrors = json['errors'];
    if (rawErrors is Map) {
      rawErrors.forEach((key, value) {
        errors[key.toString()] = _flatten(value);
      });
    } else if (rawErrors is List) {
      errors['non_field_errors'] = _flatten(rawErrors);
    }

    final attempts = json['attempts_left'];
    return ApiException(
      code: (json['code'] ?? 'unknown').toString(),
      detail: (json['detail'] ?? 'Une erreur est survenue.').toString(),
      statusCode: statusCode,
      errors: errors,
      attemptsLeft: attempts is num ? attempts.toInt() : null,
      lockedUntil: _parseDate(json['locked_until']),
      limit: _parseNum(json['limit']),
      extras: json,
    );
  }

  factory ApiException.fromResponse(Object? data, int? statusCode) {
    if (data is Map) {
      return ApiException.fromJson(
        data.map((k, v) => MapEntry(k.toString(), v)),
        statusCode: statusCode,
      );
    }
    return ApiException(
      code: statusCode == 401 ? 'not_authenticated' : 'server_error',
      detail: statusCode == 401
          ? 'Votre session a expiré. Veuillez vous reconnecter.'
          : 'Le serveur a rencontré un problème. Réessayez dans un instant.',
      statusCode: statusCode,
    );
  }

  factory ApiException.fromDio(DioException e) {
    final inner = e.error;
    if (inner is ApiException) return inner;
    switch (e.type) {
      case DioExceptionType.badResponse:
        return ApiException.fromResponse(
            e.response?.data, e.response?.statusCode);
      case DioExceptionType.cancel:
        return const ApiException(
            code: 'cancelled', detail: 'Requête annulée.');
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
      default:
        return ApiException.network();
    }
  }

  bool get isNetwork => code == networkCode;
  bool get isAccountLocked => code == 'account_locked';
  bool get isPinInvalid => code == 'pin_invalid';

  String? errorFor(String field) {
    final list = errors[field];
    return (list == null || list.isEmpty) ? null : list.first;
  }

  /// Message prêt à afficher à l'utilisateur.
  String get message {
    switch (code) {
      case 'pin_invalid':
        final n = attemptsLeft;
        if (n == null || n <= 0) return 'Code PIN incorrect.';
        return n == 1
            ? 'Code PIN incorrect. Il vous reste 1 tentative.'
            : 'Code PIN incorrect. Il vous reste $n tentatives.';
      case 'account_locked':
        final until = lockedUntil;
        return until == null
            ? 'Votre compte est temporairement verrouillé. Réessayez plus tard.'
            : 'Votre compte est verrouillé jusqu\'au ${Formatters.dateTime(until)}.';
      case 'insufficient_funds':
        return 'Solde insuffisant pour effectuer cette opération (frais inclus).';
      case 'limit_exceeded':
        final l = limit;
        return l == null
            ? 'Cette opération dépasse le plafond autorisé.'
            : 'Cette opération dépasse le plafond autorisé (${Formatters.fcfa(l)}).';
      case 'invalid_amount':
        return 'Le montant saisi est invalide.';
      case 'self_transfer':
        return 'Vous ne pouvez pas vous envoyer de l\'argent à vous-même.';
      case 'recipient_not_found':
        return 'Aucun compte ne correspond à ce bénéficiaire.';
      case 'throttled':
        return 'Trop de tentatives. Patientez un instant avant de réessayer.';
      case 'code_invalid':
        return 'Code de vérification incorrect.';
      case 'code_expired':
        return 'Ce code a expiré. Demandez un nouveau code.';
      case 'account_not_active':
        return 'Votre compte n\'est pas encore actif.';
      case 'idempotency_conflict':
        return 'Cette opération est déjà en cours de traitement. Vérifiez votre historique.';
      case 'validation_error':
        final all = errors.values.expand((e) => e).toList();
        return all.isEmpty ? detail : all.join('\n');
      case networkCode:
        return detail;
      default:
        return detail;
    }
  }

  @override
  String toString() => 'ApiException($code, $statusCode): $detail';

  static List<String> _flatten(Object? value) {
    if (value is List) return value.map((e) => e.toString()).toList();
    if (value is Map) {
      return value.values.expand<String>((v) => _flatten(v)).toList();
    }
    return <String>[value.toString()];
  }

  static DateTime? _parseDate(Object? value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString())?.toLocal();
  }

  static num? _parseNum(Object? value) {
    if (value == null) return null;
    if (value is num) return value;
    return num.tryParse(value.toString());
  }
}
