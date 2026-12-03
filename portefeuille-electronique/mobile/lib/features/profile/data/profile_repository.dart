import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/json_helpers.dart';
import '../../auth/domain/user.dart';
import '../domain/limits.dart';

/// Appels `me/*` : profil et sécurité.
class ProfileRepository {
  ProfileRepository(this._api);

  final ApiClient _api;

  Future<User> fetchMe() async {
    final data = await _api.get('me');
    return User.fromJson(asJsonMap(data));
  }

  Future<User> updateName(String fullName) async {
    final data = await _api.patch('me', data: <String, dynamic>{
      'full_name': fullName,
    });
    return User.fromJson(asJsonMap(data));
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    await _api.post('me/change-password', data: <String, dynamic>{
      'old_password': oldPassword,
      'new_password': newPassword,
    });
  }

  Future<void> changePin({
    required String oldPin,
    required String newPin,
  }) async {
    await _api.post('me/change-pin', data: <String, dynamic>{
      'old_pin': oldPin,
      'new_pin': newPin,
    });
  }

  Future<Limits> fetchLimits() async {
    final data = await _api.get('me/limits');
    return Limits.fromJson(asJsonMap(data));
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(ref.watch(apiClientProvider));
});

final limitsProvider = FutureProvider.autoDispose<Limits>((ref) {
  return ref.watch(profileRepositoryProvider).fetchLimits();
});
