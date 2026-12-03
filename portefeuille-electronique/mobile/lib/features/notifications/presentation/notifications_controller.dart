import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../data/notifications_repository.dart';
import '../domain/notification_item.dart';

class NotificationsState {
  const NotificationsState({
    required this.items,
    required this.page,
    required this.hasMore,
    this.loadingMore = false,
    this.loadMoreError,
  });

  final List<NotificationItem> items;
  final int page;
  final bool hasMore;
  final bool loadingMore;
  final String? loadMoreError;

  NotificationsState copyWith({
    List<NotificationItem>? items,
    int? page,
    bool? hasMore,
    bool? loadingMore,
    String? loadMoreError,
  }) {
    return NotificationsState(
      items: items ?? this.items,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
      loadMoreError: loadMoreError,
    );
  }
}

final unreadCountProvider = FutureProvider.autoDispose<int>((ref) {
  return ref.watch(notificationsRepositoryProvider).unreadCount();
});

class NotificationsController
    extends AutoDisposeAsyncNotifier<NotificationsState> {
  @override
  Future<NotificationsState> build() async {
    final page = await ref.read(notificationsRepositoryProvider).list(page: 1);
    return NotificationsState(
      items: page.results,
      page: 1,
      hasMore: page.hasNext,
    );
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || !current.hasMore || current.loadingMore) return;
    state = AsyncData(current.copyWith(loadingMore: true));
    try {
      final next = await ref
          .read(notificationsRepositoryProvider)
          .list(page: current.page + 1);
      state = AsyncData(current.copyWith(
        items: <NotificationItem>[...current.items, ...next.results],
        page: current.page + 1,
        hasMore: next.hasNext,
        loadingMore: false,
      ));
    } on ApiException catch (e) {
      state = AsyncData(
        current.copyWith(loadingMore: false, loadMoreError: e.message),
      );
    }
  }

  /// Marque comme lue (mise à jour optimiste).
  Future<void> markRead(NotificationItem item) async {
    final current = state.valueOrNull;
    if (current == null || item.isRead) return;
    state = AsyncData(current.copyWith(
      items: <NotificationItem>[
        for (final n in current.items)
          if (n.id == item.id) n.copyWith(isRead: true) else n,
      ],
    ));
    try {
      await ref.read(notificationsRepositoryProvider).markRead(item.id);
    } on ApiException {
      // Non bloquant : sera resynchronisé au prochain chargement.
    }
    ref.invalidate(unreadCountProvider);
  }

  /// Lève une ApiException en cas d'échec.
  Future<void> markAllRead() async {
    await ref.read(notificationsRepositoryProvider).markAllRead();
    final current = state.valueOrNull;
    if (current != null) {
      state = AsyncData(current.copyWith(
        items: <NotificationItem>[
          for (final n in current.items) n.copyWith(isRead: true),
        ],
      ));
    }
    ref.invalidate(unreadCountProvider);
  }
}

final notificationsControllerProvider = AsyncNotifierProvider.autoDispose<
    NotificationsController, NotificationsState>(NotificationsController.new);
