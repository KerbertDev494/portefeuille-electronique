import 'user.dart';

/// Résultat de auth/set-pin et auth/pin.
class AuthSession {
  const AuthSession({
    required this.access,
    required this.refresh,
    required this.user,
  });

  final String access;
  final String refresh;
  final User user;
}

/// Résultat de auth/register et auth/resend-code.
class CodeInfo {
  const CodeInfo({required this.expiresIn, this.debugCode});

  /// Durée de validité du code, en secondes.
  final int expiresIn;

  /// Présent uniquement si le backend est en DEBUG.
  final String? debugCode;
}
