import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/token_storage.dart';
import '../../profile/data/profile_repository.dart';
import '../data/auth_repository.dart';
import '../domain/auth_models.dart';
import '../domain/user.dart';

enum AuthStatus { unknown, unauthenticated, authenticated }

class AuthState extends Equatable {
  const AuthState({required this.status, this.user});

  final AuthStatus status;
  final User? user;

  @override
  List<Object?> get props => <Object?>[status, user];
}

/// État d'authentification global ; le routeur redirige selon `status`.
class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    // Session perdue (refresh refusé par le serveur) -> déconnexion.
    ref.listen<int>(sessionExpiredProvider, (previous, next) => forceLogout());
    Future<void>.microtask(_bootstrap);
    return const AuthState(status: AuthStatus.unknown);
  }

  /// Au démarrage : si des jetons existent, charge le profil.
  Future<void> _bootstrap() async {
    final tokens = ref.read(tokenStorageProvider);
    final refresh = await tokens.readRefresh();
    if (refresh == null || refresh.isEmpty) {
      _setUnauthenticated();
      return;
    }
    try {
      final user = await ref.read(profileRepositoryProvider).fetchMe();
      state = AuthState(status: AuthStatus.authenticated, user: user);
    } on ApiException catch (e) {
      // Hors ligne : on garde les jetons pour la prochaine tentative.
      if (!e.isNetwork) await tokens.clear();
      _setUnauthenticated();
    }
  }

  void _setUnauthenticated() {
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  /// Étape 1 : mot de passe. Renvoie le `pin_token`.
  Future<String> login(String identifier, String password) {
    return ref
        .read(authRepositoryProvider)
        .login(identifier: identifier, password: password);
  }

  /// Étape 2 : PIN. En cas de succès, le routeur bascule vers l'accueil.
  Future<void> verifyPin({required String pinToken, required String pin}) async {
    final session = await ref
        .read(authRepositoryProvider)
        .verifyPin(pinToken: pinToken, pin: pin);
    _authenticate(session);
  }

  /// Fin d'inscription : création du PIN, compte actif, session ouverte.
  Future<void> completePinSetup({
    required String pinToken,
    required String pin,
  }) async {
    final session = await ref
        .read(authRepositoryProvider)
        .setPin(pinToken: pinToken, pin: pin);
    _authenticate(session);
  }

  void _authenticate(AuthSession session) {
    state = AuthState(status: AuthStatus.authenticated, user: session.user);
  }

  void updateUser(User user) {
    state = AuthState(status: AuthStatus.authenticated, user: user);
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    _setUnauthenticated();
  }

  /// Déconnexion locale immédiate (jetons déjà vidés).
  void forceLogout() {
    if (state.status != AuthStatus.unauthenticated) {
      _setUnauthenticated();
    }
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AuthState>(AuthController.new);
