import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/paginated.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/status_chip.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/presentation/widgets/transaction_tile.dart';
import '../data/admin_repository.dart';
import '../domain/admin_models.dart';
import 'admin_providers.dart';
import 'admin_widgets.dart';

/// Opérations : filtres, approbation / rejet des retraits en attente.
class AdminTransactionsPage extends ConsumerStatefulWidget {
  const AdminTransactionsPage({super.key});

  @override
  ConsumerState<AdminTransactionsPage> createState() =>
      _AdminTransactionsPageState();
}

class _AdminTransactionsPageState
    extends ConsumerState<AdminTransactionsPage> {
  static const List<(String, String)> _statuses = <(String, String)>[
    ('En attente', 'pending'),
    ('Validées', 'success'),
    ('Échouées', 'failed'),
    ('Toutes', ''),
  ];
  static const List<(String, String)> _types = <(String, String)>[
    ('Tous types', ''),
    ('Retraits', 'withdrawal'),
    ('Transferts', 'transfer'),
    ('Recharges', 'recharge'),
  ];

  final GlobalKey<AdminPagedListState<AdminTransaction>> _listKey =
      GlobalKey<AdminPagedListState<AdminTransaction>>();
  String _status = 'pending';
  String _type = '';
  String _query = '';
  final Set<String> _busy = <String>{};

  Future<Paginated<AdminTransaction>> _fetch(int page) {
    return ref.read(adminRepositoryProvider).transactions(
          status: _status.isEmpty ? null : _status,
          type: _type.isEmpty ? null : _type,
          q: _query.isEmpty ? null : _query,
          page: page,
        );
  }

  Future<void> _decide(AdminTransaction tx, {required bool approve}) async {
    final amount = Formatters.fcfa(tx.amount);
    final who = tx.sender?.display ?? 'l\'utilisateur';
    final confirmed = await showConfirmDialog(
      context,
      title: approve ? 'Approuver ce retrait ?' : 'Rejeter ce retrait ?',
      message: approve
          ? 'Le retrait ${tx.reference} de $amount demandé par $who sera '
              'marqué comme validé. Cette action est tracée dans le journal '
              'd\'audit.'
          : 'Le retrait ${tx.reference} de $amount demandé par $who sera '
              'rejeté. Le montant et les frais seront remboursés sur le '
              'portefeuille de l\'utilisateur par une opération inverse '
              'tracée (remboursement).',
      confirmLabel: approve ? 'Approuver' : 'Rejeter et rembourser',
      destructive: !approve,
    );
    if (!confirmed || !mounted) return;

    setState(() => _busy.add(tx.id));
    try {
      final repo = ref.read(adminRepositoryProvider);
      final updated =
          approve ? await repo.approve(tx.id) : await repo.reject(tx.id);
      ref.invalidate(adminStatsProvider);
      if (!mounted) return;
      _listKey.currentState?.replaceItem((t) => t.id == tx.id, updated);
      showAdminSnack(
        context,
        approve
            ? 'Retrait approuvé.'
            : 'Retrait rejeté : l\'utilisateur a été remboursé.',
      );
    } catch (e) {
      if (!mounted) return;
      showAdminSnack(context, adminErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy.remove(tx.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Opérations')),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            AdminSearchField(
              hint: 'Référence, nom ou numéro',
              initialValue: _query,
              onSubmitted: (v) => setState(() => _query = v),
            ),
            FilterChipsRow<String>(
              options: _statuses,
              selected: _status,
              onSelected: (v) => setState(() => _status = v),
            ),
            const SizedBox(height: 4),
            FilterChipsRow<String>(
              options: _types,
              selected: _type,
              onSelected: (v) => setState(() => _type = v),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: AdminPagedList<AdminTransaction>(
                key: _listKey,
                resetKey: '$_status|$_type|$_query',
                fetch: _fetch,
                emptyIcon: Icons.swap_horiz,
                emptyTitle: 'Aucune opération',
                emptyMessage: 'Aucune opération ne correspond à ces filtres.',
                itemBuilder: (context, tx) => _AdminTxTile(
                  tx: tx,
                  busy: _busy.contains(tx.id),
                  onApprove: () => _decide(tx, approve: true),
                  onReject: () => _decide(tx, approve: false),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminTxTile extends StatelessWidget {
  const _AdminTxTile({
    required this.tx,
    required this.busy,
    required this.onApprove,
    required this.onReject,
  });

  final AdminTransaction tx;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final from = tx.sender?.display ?? '-';
    final to = tx.beneficiary?.display ?? '-';
    final StatusChip chip = transactionStatusChip(tx.status);
    return Semantics(
      container: true,
      label: '${tx.type.label}, ${tx.reference}, ${Formatters.fcfa(tx.amount)}, '
          'statut ${tx.status.label}, ${Formatters.dateTime(tx.createdAt)}',
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    tx.type.label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
                chip,
              ],
            ),
            const SizedBox(height: 4),
            Text(
              tx.reference,
              style: const TextStyle(color: AppColors.mist, fontSize: 12),
            ),
            const SizedBox(height: 8),
            Text(
              Formatters.fcfa(tx.amount),
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
            if (tx.fee > 0)
              Text(
                'Frais : ${Formatters.fcfa(tx.fee)}',
                style: const TextStyle(color: AppColors.mist, fontSize: 13),
              ),
            const SizedBox(height: 6),
            Text('De : $from', style: const TextStyle(fontSize: 13)),
            Text('Vers : $to', style: const TextStyle(fontSize: 13)),
            if (tx.method.isNotEmpty)
              Text(
                'Mode : ${tx.method}',
                style: const TextStyle(fontSize: 13, color: AppColors.mist),
              ),
            const SizedBox(height: 2),
            Text(
              Formatters.dateTime(tx.createdAt),
              style: const TextStyle(color: AppColors.mist, fontSize: 12),
            ),
            if (tx.isPendingWithdrawal) ...<Widget>[
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: AppButton(
                      label: 'Rejeter',
                      icon: Icons.close,
                      variant: AppButtonVariant.danger,
                      onPressed: busy ? null : onReject,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppButton(
                      label: 'Approuver',
                      icon: Icons.check,
                      loading: busy,
                      onPressed: busy ? null : onApprove,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
