import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Préférences locales non sensibles, persistées via flutter_secure_storage.
/// Toute erreur de stockage est absorbée.
class AppPrefs {
  AppPrefs([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  final FlutterSecureStorage _storage;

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

  Future<bool> isBalanceHidden() => _readBool(_balanceHiddenKey);

  Future<void> setBalanceHidden(bool value) =>
      _writeBool(_balanceHiddenKey, value);
}

final appPrefsProvider = Provider<AppPrefs>((ref) => AppPrefs());
