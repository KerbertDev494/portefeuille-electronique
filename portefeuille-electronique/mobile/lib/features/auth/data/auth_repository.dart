import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/json_helpers.dart';
import '../../../core/storage/token_storage.dart';
import '../domain/auth_models.dart';
import '../domain/user.dart';

/// Appels `auth/*` du backend.
class AuthRepository {
  AuthRepository(this._api, this._tokens);

  final ApiClient _api;
  final TokenStorage _tokens;

  Future<CodeInfo> register({
    required String identifier,
    required String fullName,
    required String password,
  }) async {
    final data = await _api.post('auth/register', data: <String, dynamic>{
      'identifier': identifier,
      'full_name': fullName,
      'password': password,
    });
    return _codeInfo(data);
  }

  Future<CodeInfo> resendCode(String identifier) async {
    final data = await _api.post('auth/resend-code', data: <String, dynamic>{
      'identifier': identifier,
    });
    return _codeInfo(data);
  }

  /// Vérifie le code et renvoie le `pin_token` (valable 15 min).
  Future<String> verify({
    required String identifier,
    required String code,
  }) async {
    final data = await _api.post('auth/verify', data: <String, dynamic>{
      'identifier': identifier,
      'code': code,
    });
    return (asJsonMap(data)['pin_token'] ?? '').toString();
  }

  /// Crée le PIN, active le compte et ouvre la session.
  Future<AuthSession> setPin({
    required String pinToken,
    required String pin,
  }) async {
    final data = await _api.post('auth/set-pin', data: <String, dynamic>{
      'pin_token': pinToken,
      'pin': pin,
    });
    return _saveSession(data);
  }

  /// Étape 1 de la connexion : mot de passe -> `pin_token` (5 min).
  Future<String> login({
    required String identifier,
    required String password,
  }) async {
    final data = await _api.post('auth/login', data: <String, dynamic>{
      'identifier': identifier,
      'password': password,
    });
    return (asJsonMap(data)['pin_token'] ?? '').toString();
  }

  /// Étape 2 de la connexion : PIN -> session.
  Future<AuthSession> verifyPin({
    required String pinToken,
    required String pin,
  }) async {
    final data = await _api.post('auth/pin', data: <String, dynamic>{
      'pin_token': pinToken,
      'pin': pin,
    });
    return _saveSession(data);
  }

  /// Déconnexion : invalide le refresh côté serveur (au mieux) puis vide les jetons.
  Future<void> logout() async {
    try {
      final refresh = await _tokens.readRefresh();
      if (refresh != null) {
        await _api.post('auth/logout', data: <String, dynamic>{'refresh': refresh});
      }
    } catch (_) {
      // Même si le serveur est injoignable, on déconnecte localement.
    } finally {
      await _tokens.clear();
    }
  }

  CodeInfo _codeInfo(Object? data) {
    final map = asJsonMap(data);
    final expires = map['expires_in'];
    final debug = map['debug_code'];
    return CodeInfo(
      expiresIn: expires is num ? expires.toInt() : 0,
      debugCode: debug?.toString(),
    );
  }

  Future<AuthSession> _saveSession(Object? data) async {
    final map = asJsonMap(data);
    final access = (map['access'] ?? '').toString();
    final refresh = (map['refresh'] ?? '').toString();
    await _tokens.saveTokens(access: access, refresh: refresh);
    return AuthSession(
      access: access,
      refresh: refresh,
      user: User.fromJson(asJsonMap(map['user'])),
    );
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    ref.watch(apiClientProvider),
    ref.watch(tokenStorageProvider),
  );
});
