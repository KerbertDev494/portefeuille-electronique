import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Préférences locales non sensibles (drapeaux), persistées via
/// flutter_secure_storage. Toute erreur de stockage est absorbée.
class AppPrefs {
  AppPrefs([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  final FlutterSecureStorage _storage;

  static const _onboardingKey = 'onboarding_seen';
  static const _balanceHiddenKey = 'balance_hidden';

  Future<bool> _readBool(String key) async {
    try {
      final value =
          await _storage.read(key: key).timeout(const Duration(seconds: 3));
      return value == '1';
    } catch (_) {
      return false;
    }
  }

  Future<void> _writeBool(String key, bool value) async {
    try {
      await _storage.write(key: key, value: value ? '1' : '0');
    } catch (_) {
      // Non bloquant : la préférence ne sera simplement pas mémorisée.
    }
  }

  Future<bool> isOnboardingSeen() => _readBool(_onboardingKey);

  Future<void> setOnboardingSeen() => _writeBool(_onboardingKey, true);

  Future<bool> isBalanceHidden() => _readBool(_balanceHiddenKey);

  Future<void> setBalanceHidden(bool value) =>
      _writeBool(_balanceHiddenKey, value);
}

final appPrefsProvider = Provider<AppPrefs>((ref) => AppPrefs());

/// État du drapeau « bienvenue déjà vu ».
enum OnboardingStatus { unknown, notSeen, seen }

class OnboardingController extends Notifier<OnboardingStatus> {
  @override
  OnboardingStatus build() {
    Future<void>.microtask(_load);
    return OnboardingStatus.unknown;
  }

  Future<void> _load() async {
    final seen = await ref.read(appPrefsProvider).isOnboardingSeen();
    // Si l'écran a déjà été terminé entre-temps, on ne l'écrase pas.
    if (state != OnboardingStatus.unknown) return;
    state = seen ? OnboardingStatus.seen : OnboardingStatus.notSeen;
  }

  /// Marque l'accueil comme vu (le routeur redirige alors vers /login).
  Future<void> complete() async {
    state = OnboardingStatus.seen;
    await ref.read(appPrefsProvider).setOnboardingSeen();
  }
}

final onboardingProvider =
    NotifierProvider<OnboardingController, OnboardingStatus>(
        OnboardingController.new);
