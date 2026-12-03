import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/json_helpers.dart';
import '../../../core/network/paginated.dart';
import '../domain/notification_item.dart';

class NotificationsRepository {
  NotificationsRepository(this._api);

  final ApiClient _api;

  Future<Paginated<NotificationItem>> list({int page = 1}) async {
    final data = await _api.get('notifications', query: <String, dynamic>{
      'page': page,
    });
    return Paginated<NotificationItem>.fromJson(data, NotificationItem.fromJson);
  }

  Future<int> unreadCount() async {
    final data = await _api.get('notifications/unread-count');
    final count = asJsonMap(data)['count'];
    return count is num ? count.toInt() : 0;
  }

  Future<void> markRead(String id) async {
    await _api.post('notifications/$id/read');
  }

  Future<void> markAllRead() async {
    await _api.post('notifications/read-all');
  }
}

final notificationsRepositoryProvider = Provider<NotificationsRepository>((ref) {
  return NotificationsRepository(ref.watch(apiClientProvider));
});
