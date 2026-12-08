import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/page_back_button.dart';
import '../../../core/widgets/state_views.dart';
import '../domain/notification_item.dart';
import 'notifications_controller.dart';

class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(notificationsControllerProvider);
    final hasUnread =
        async.valueOrNull?.items.any((n) => !n.isRead) ?? false;

    return Scaffold(
      appBar: AppBar(
        leading: const PageBackButton(fallbackLocation: '/home'),
        title: const Text('Notifications'),
        actions: <Widget>[
          if (hasUnread)
            TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () async {
                try {
                  await ref
                      .read(notificationsControllerProvider.notifier)
                      .markAllRead();
                } on ApiException catch (e) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(e.message)));
                }
              },
              child: const Text('Tout marquer comme lu'),
            ),
        ],
      ),
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView.from(
          e,
          onRetry: () => ref.invalidate(notificationsControllerProvider),
        ),
        data: (state) {
          if (state.items.isEmpty) {
            return const EmptyView(
              icon: Icons.notifications_none,
              title: 'Aucune notification',
              message: 'Vos alertes d\'opérations et de sécurité apparaîtront ici.',
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(notificationsControllerProvider);
              ref.invalidate(unreadCountProvider);
              try {
                await ref.read(notificationsControllerProvider.future);
              } catch (_) {}
            },
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: state.items.length + 1,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                if (index == state.items.length) {
                  return _Footer(state: state);
                }
                return _NotificationTile(item: state.items[index]);
              },
            ),
          );
        },
      ),
    );
  }
}

class _Footer extends ConsumerWidget {
  const _Footer({required this.state});

  final NotificationsState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!state.hasMore) return const SizedBox(height: 8);
    return Column(
      children: <Widget>[
        if (state.loadMoreError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InlineBanner(message: state.loadMoreError!),
          ),
        AppButton(
          label: 'Voir plus',
          variant: AppButtonVariant.secondary,
          loading: state.loadingMore,
          onPressed: () =>
              ref.read(notificationsControllerProvider.notifier).loadMore(),
        ),
      ],
    );
  }
}

class _NotificationTile extends ConsumerWidget {
  const _NotificationTile({required this.item});

  final NotificationItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kindLabel = item.isSecurity ? 'Sécurité' : 'Transaction';
    final icon = item.isSecurity ? Icons.shield_outlined : Icons.receipt_long_outlined;
    final date = Formatters.dateTime(item.createdAt);

    return Semantics(
      button: true,
      label: '${item.isRead ? 'Lue' : 'Non lue'}. $kindLabel. ${item.message}. $date',
      excludeSemantics: true,
      child: AppCard(
        color: item.isRead ? Colors.white : AppColors.mint,
        onTap: () {
          ref.read(notificationsControllerProvider.notifier).markRead(item);
          final txId = item.transactionId;
          if (txId != null && txId.isNotEmpty) {
            context.push('/receipt/$txId');
          }
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(icon, color: AppColors.emerald),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Text(
                          kindLabel,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.emerald,
                          ),
                        ),
                        if (!item.isRead) ...<Widget>[
                          const SizedBox(width: 8),
                          const Icon(Icons.circle, size: 8, color: AppColors.saffron),
                          const SizedBox(width: 4),
                          const Text(
                            'Non lue',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.pendingFg,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.message,
                      style: TextStyle(
                        fontWeight:
                            item.isRead ? FontWeight.w500 : FontWeight.w800,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      date,
                      style: const TextStyle(color: AppColors.mist, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
