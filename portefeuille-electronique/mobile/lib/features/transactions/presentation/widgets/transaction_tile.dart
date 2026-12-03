import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../domain/transaction.dart';

/// Chip de statut pour une transaction (icône + libellé).
StatusChip transactionStatusChip(TransactionStatus status) {
  final StatusKind kind;
  switch (status) {
    case TransactionStatus.success:
      kind = StatusKind.success;
    case TransactionStatus.pending:
      kind = StatusKind.pending;
    case TransactionStatus.failed:
      kind = StatusKind.failed;
    case TransactionStatus.unknown:
      kind = StatusKind.info;
  }
  return StatusChip(kind: kind, label: status.label);
}

IconData transactionIcon(Transaction t) {
  switch (t.type) {
    case TransactionType.recharge:
      return Icons.add_circle_outline;
    case TransactionType.transfer:
      return t.incoming ? Icons.south_west : Icons.north_east;
    case TransactionType.withdrawal:
      return Icons.payments_outlined;
    case TransactionType.reversal:
      return Icons.undo;
    case TransactionType.unknown:
      return Icons.swap_horiz;
  }
}

/// Ligne d'opération (accueil, historique). Ouvre le reçu au toucher.
class TransactionTile extends StatelessWidget {
  const TransactionTile({super.key, required this.transaction});

  final Transaction transaction;

  @override
  Widget build(BuildContext context) {
    final t = transaction;
    final amount = Formatters.signedFcfa(t.amount, incoming: t.incoming);
    final date = Formatters.dateTime(t.createdAt);

    return Semantics(
      button: true,
      label: '${t.title}, $amount, ${t.status.label}, $date. Ouvrir le reçu.',
      excludeSemantics: true,
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: () => context.push('/receipt/${t.id}', extra: t),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AppColors.mint,
                  shape: BoxShape.circle,
                ),
                child: Icon(transactionIcon(t), color: AppColors.emerald),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      t.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      date,
                      style: const TextStyle(color: AppColors.mist, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Text(
                    amount,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  transactionStatusChip(t.status),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
