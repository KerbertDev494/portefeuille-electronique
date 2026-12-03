import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/paginated.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/status_chip.dart';
import '../data/admin_repository.dart';
import '../domain/admin_models.dart';
import 'admin_providers.dart';
import 'admin_widgets.dart';

/// Utilisateurs : recherche, filtre de statut, bloquer / débloquer.
class AdminUsersPage extends ConsumerStatefulWidget {
  const AdminUsersPage({super.key});

  @override
  ConsumerState<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends ConsumerState<AdminUsersPage> {
  static const List<(String, String)> _statuses = <(String, String)>[
    ('Tous', ''),
    ('Actifs', AdminUserStatus.active),
    ('Bloqués', AdminUserStatus.blocked),
    ('En attente', AdminUserStatus.pending),
  ];

  final GlobalKey<AdminPagedListState<AdminUser>> _listKey =
      GlobalKey<AdminPagedListState<AdminUser>>();
  String _status = '';
  String _query = '';
  final Set<String> _busy = <String>{};

  Future<Paginated<AdminUser>> _fetch(int page) {
    return ref.read(adminRepositoryProvider).users(
          status: _status.isEmpty ? null : _status,
          q: _query.isEmpty ? null : _query,
          page: page,
        );
  }

  Future<void> _toggle(AdminUser user) async {
    final block = !user.isBlocked;
    final confirmed = await showConfirmDialog(
      context,
      title: block ? 'Bloquer ce compte ?' : 'Débloquer ce compte ?',
      message: block
          ? '${user.displayName} (${user.identifier}) ne pourra plus se '
              'connecter ni effectuer d\'opération. L\'utilisateur sera '
              'prévenu par notification.'
          : '${user.displayName} (${user.identifier}) retrouvera l\'accès à '
              'son compte. L\'utilisateur sera prévenu par notification.',
      confirmLabel: block ? 'Bloquer' : 'Débloquer',
      destructive: block,
    );
    if (!confirmed || !mounted) return;

    setState(() => _busy.add(user.id));
    try {
      final repo = ref.read(adminRepositoryProvider);
      final updated =
          block ? await repo.blockUser(user.id) : await repo.unblockUser(user.id);
      ref.invalidate(adminStatsProvider);
      if (!mounted) return;
      _listKey.currentState?.replaceItem((u) => u.id == user.id, updated);
      showAdminSnack(context, block ? 'Compte bloqué.' : 'Compte débloqué.');
    } catch (e) {
      if (!mounted) return;
      showAdminSnack(context, adminErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy.remove(user.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Utilisateurs')),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            AdminSearchField(
              hint: 'Nom, e-mail ou téléphone',
              initialValue: _query,
              onSubmitted: (v) => setState(() => _query = v),
            ),
            FilterChipsRow<String>(
              options: _statuses,
              selected: _status,
              onSelected: (v) => setState(() => _status = v),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: AdminPagedList<AdminUser>(
                key: _listKey,
                resetKey: '$_status|$_query',
                fetch: _fetch,
                emptyIcon: Icons.people_outline,
                emptyTitle: 'Aucun utilisateur',
                emptyMessage: 'Aucun compte ne correspond à cette recherche.',
                itemBuilder: (context, user) => _UserTile(
                  user: user,
                  busy: _busy.contains(user.id),
                  onToggle: () => _toggle(user),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

StatusKind _userStatusKind(String status) {
  switch (status) {
    case AdminUserStatus.active:
      return StatusKind.success;
    case AdminUserStatus.blocked:
      return StatusKind.failed;
    case AdminUserStatus.pending:
      return StatusKind.pending;
    default:
      return StatusKind.info;
  }
}

class _UserTile extends StatelessWidget {
  const _UserTile({
    required this.user,
    required this.busy,
    required this.onToggle,
  });

  final AdminUser user;
  final bool busy;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final statusLabel = AdminUserStatus.label(user.status);
    return Semantics(
      container: true,
      label: '${user.displayName}, ${user.identifier}, solde '
          '${Formatters.fcfa(user.balance)}, statut $statusLabel',
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.mint,
                  child: Text(
                    Formatters.initials(user.displayName),
                    style: const TextStyle(
                      color: AppColors.emerald,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        user.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        user.identifier,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.mist,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                StatusChip(kind: _userStatusKind(user.status), label: statusLabel),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Solde : ${Formatters.fcfa(user.balance)}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                if (!user.isAdmin)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: user.isBlocked
                          ? AppColors.emerald
                          : AppColors.failedFg,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: busy ? null : onToggle,
                    icon: busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            user.isBlocked
                                ? Icons.lock_open_outlined
                                : Icons.block,
                            size: 18,
                          ),
                    label: Text(user.isBlocked ? 'Débloquer' : 'Bloquer'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
