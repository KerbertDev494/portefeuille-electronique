import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../storage/token_storage.dart';
import 'api_exception.dart';
import 'json_helpers.dart';

/// Incrémenté quand la session est définitivement perdue (refresh refusé).
/// Le contrôleur d'authentification l'écoute pour déconnecter l'utilisateur.
final sessionExpiredProvider = StateProvider<int>((ref) => 0);

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    tokenStorage: ref.watch(tokenStorageProvider),
    onSessionExpired: () {
      ref.read(sessionExpiredProvider.notifier).state++;
    },
  );
});

/// Client HTTP (Dio) :
/// - ajoute `Authorization: Bearer <access>` sur les routes protégées ;
/// - sur 401, tente `auth/token/refresh` une seule fois puis rejoue la requête ;
/// - si le refresh est refusé, vide les jetons et signale la session expirée.
class ApiClient {
  ApiClient({
    required TokenStorage tokenStorage,
    required void Function() onSessionExpired,
    String? baseUrl,
  })  : _tokens = tokenStorage,
        _onSessionExpired = onSessionExpired {
    final options = BaseOptions(
      baseUrl: _normalize(baseUrl ?? AppConfig.apiBaseUrl),
      connectTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
      contentType: Headers.jsonContentType,
      headers: <String, dynamic>{'Accept': 'application/json'},
    );
    _dio = Dio(options);
    // Instance sans intercepteur pour le refresh (évite les boucles).
    _refreshDio = Dio(options.copyWith());
    _dio.interceptors.add(
      InterceptorsWrapper(onRequest: _onRequest, onError: _onError),
    );
  }

  final TokenStorage _tokens;
  final void Function() _onSessionExpired;
  late final Dio _dio;
  late final Dio _refreshDio;
  Future<bool>? _refreshing;

  static String _normalize(String url) => url.endsWith('/') ? url : '$url/';

  static bool _isAuthPath(String path) {
    final p = path.startsWith('/') ? path.substring(1) : path;
    return p.startsWith('auth/');
  }

  Future<void> _onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!_isAuthPath(options.path)) {
      final token = await _tokens.readAccess();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  Future<void> _onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final request = err.requestOptions;
    final is401 = err.response?.statusCode == 401;
    if (!is401 || _isAuthPath(request.path) || request.extra['retried'] == true) {
      handler.next(err);
      return;
    }

    final refreshed = await _refreshTokens();
    if (!refreshed) {
      handler.next(err);
      return;
    }

    try {
      final access = await _tokens.readAccess();
      request.extra['retried'] = true;
      if (access != null) {
        request.headers['Authorization'] = 'Bearer $access';
      }
      final response = await _dio.fetch<dynamic>(request);
      handler.resolve(response);
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  /// Un seul refresh à la fois, partagé entre les requêtes concurrentes.
  Future<bool> _refreshTokens() {
    final running = _refreshing;
    if (running != null) return running;
    final future = _doRefresh().whenComplete(() => _refreshing = null);
    _refreshing = future;
    return future;
  }

  Future<bool> _doRefresh() async {
    final refresh = await _tokens.readRefresh();
    if (refresh == null || refresh.isEmpty) {
      await _expire();
      return false;
    }
    try {
      final response = await _refreshDio.post<dynamic>(
        'auth/token/refresh',
        data: <String, dynamic>{'refresh': refresh},
      );
      final data = asJsonMap(response.data);
      final access = data['access'] as String?;
      if (access == null) {
        await _expire();
        return false;
      }
      await _tokens.saveTokens(
        access: access,
        refresh: (data['refresh'] as String?) ?? refresh,
      );
      return true;
    } on DioException catch (e) {
      // Refus explicite du serveur : la session est perdue.
      // Panne réseau : on garde les jetons, la requête d'origine échouera.
      if (e.response != null) await _expire();
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> _expire() async {
    await _tokens.clear();
    _onSessionExpired();
  }

  // --- API publique : renvoie `response.data`, lève ApiException ---

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) {
    return _send(() => _dio.get<dynamic>(
          path,
          queryParameters: _clean(query),
        ));
  }

  Future<dynamic> post(
    String path, {
    Object? data,
    Map<String, String>? headers,
  }) {
    return _send(() => _dio.post<dynamic>(
          path,
          data: data,
          options: headers == null ? null : Options(headers: headers),
        ));
  }

  Future<dynamic> put(String path, {Object? data}) {
    return _send(() => _dio.put<dynamic>(path, data: data));
  }

  Future<dynamic> patch(String path, {Object? data}) {
    return _send(() => _dio.patch<dynamic>(path, data: data));
  }

  Future<dynamic> _send(Future<Response<dynamic>> Function() call) async {
    try {
      final response = await call();
      return response.data;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  static Map<String, dynamic>? _clean(Map<String, dynamic>? query) {
    if (query == null) return null;
    final cleaned = <String, dynamic>{};
    query.forEach((key, value) {
      if (value == null) return;
      if (value is String && value.isEmpty) return;
      cleaned[key] = value;
    });
    return cleaned;
  }
}
