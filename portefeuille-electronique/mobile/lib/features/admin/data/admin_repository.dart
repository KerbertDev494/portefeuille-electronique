import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/json_helpers.dart';
import '../../../core/network/paginated.dart';
import '../domain/admin_models.dart';

/// Appels `admin/*` (rôle administrateur uniquement).
class AdminRepository {
  AdminRepository(this._api);

  final ApiClient _api;

  Future<AdminStats> stats() async {
    final data = await _api.get('admin/stats');
    return AdminStats.fromJson(asJsonMap(data));
  }

  Future<Paginated<AdminUser>> users({
    String? status,
    String? q,
    int page = 1,
  }) async {
    final data = await _api.get('admin/users', query: <String, dynamic>{
      'status': status,
      'q': q,
      'page': page,
    });
    return Paginated<AdminUser>.fromJson(data, AdminUser.fromJson);
  }

  Future<AdminUser> blockUser(String id) async {
    final data = await _api.post('admin/users/$id/block');
    return AdminUser.fromJson(asJsonMap(data));
  }

  Future<AdminUser> unblockUser(String id) async {
    final data = await _api.post('admin/users/$id/unblock');
    return AdminUser.fromJson(asJsonMap(data));
  }

  Future<Paginated<AdminTransaction>> transactions({
    String? type,
    String? status,
    String? q,
    int page = 1,
  }) async {
    final data = await _api.get('admin/transactions', query: <String, dynamic>{
      'type': type,
      'status': status,
      'q': q,
      'page': page,
    });
    return Paginated<AdminTransaction>.fromJson(
        data, AdminTransaction.fromJson);
  }

  Future<AdminTransaction> approve(String id) async {
    final data = await _api.post('admin/transactions/$id/approve');
    return AdminTransaction.fromJson(asJsonMap(data));
  }

  Future<AdminTransaction> reject(String id) async {
    final data = await _api.post('admin/transactions/$id/reject');
    return AdminTransaction.fromJson(asJsonMap(data));
  }

  Future<List<AdminSetting>> settings() async {
    final data = await _api.get('admin/settings');
    return asJsonList(data)
        .map((e) => AdminSetting.fromJson(asJsonMap(e)))
        .toList();
  }

  /// PUT admin/settings `{name: value, ...}` ; renvoie la liste à jour.
  Future<List<AdminSetting>> updateSettings(Map<String, int> values) async {
    final data = await _api.put('admin/settings', data: values);
    return asJsonList(data)
        .map((e) => AdminSetting.fromJson(asJsonMap(e)))
        .toList();
  }

  Future<Paginated<AuditLogEntry>> auditLogs({
    String? action,
    String? q,
    int page = 1,
  }) async {
    final data = await _api.get('admin/audit-logs', query: <String, dynamic>{
      'action': action,
      'q': q,
      'page': page,
    });
    return Paginated<AuditLogEntry>.fromJson(data, AuditLogEntry.fromJson);
  }
}

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository(ref.watch(apiClientProvider));
});
