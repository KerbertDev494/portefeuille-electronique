import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_chip.dart';
import '../domain/receipt_text.dart';
import '../domain/transaction.dart';
import 'transactions_providers.dart';
import 'widgets/transaction_tile.dart';

/// Reçu numérique d'une opération.
class ReceiptPage extends ConsumerWidget {
  const ReceiptPage({super.key, required this.id, this.initial});

  final String id;

  /// Transaction déjà connue (affichée pendant le chargement du reçu).
  final Transaction? initial;

  void _close(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(receiptProvider(id));
    final tx = async.valueOrNull ?? initial;

    return PopScope(
      canPop: context.canPop(),
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) context.go('/home');
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Reçu'),
          leading: IconButton(
            tooltip: 'Retour',
            icon: const Icon(Icons.arrow_back),
            onPressed: () => _close(context),
          ),
        ),
        body: tx != null
            ? _ReceiptBody(transaction: tx, onDone: () => _close(context))
            : async.when(
                loading: () => const LoadingView(),
                error: (e, _) => ErrorView.from(
                  e,
                  onRetry: () => ref.invalidate(receiptProvider(id)),
                ),
                data: (t) => _ReceiptBody(
                  transaction: t,
                  onDone: () => _close(context),
                ),
              ),
      ),
    );
  }
}

class _ReceiptBody extends StatelessWidget {
  const _ReceiptBody({required this.transaction, required this.onDone});

  final Transaction transaction;
  final VoidCallback onDone;

  Future<void> _share(BuildContext context) async {
    final t = transaction;
    try {
      await Share.share(buildReceiptText(t), subject: 'Reçu ${t.reference}');
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de partager le reçu.')),
      );
    }
  }

  /// TODO(pdf) : générer un vrai PDF (package `pdf` + `printing`) et
  /// l'enregistrer dans les téléchargements. Pour l'instant, le texte du reçu
  /// est proposé comme fichier .txt via la feuille de partage système
  /// (permet « Enregistrer dans Fichiers »), avec repli sur le partage de texte.
  Future<void> _download(BuildContext context) async {
    final t = transaction;
    final text = buildReceiptText(t);
    final fileName = 'recu-${t.reference}.txt';
    try {
      final file = XFile.fromData(
        Uint8List.fromList(utf8.encode(text)),
        mimeType: 'text/plain',
        name: fileName,
      );
      await Share.shareXFiles(
        <XFile>[file],
        subject: 'Reçu ${t.reference}',
        fileNameOverrides: <String>[fileName],
      );
    } catch (_) {
      try {
        await Share.share(text, subject: 'Reçu ${t.reference}');
      } catch (_) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible d\'enregistrer le reçu.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = transaction;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Center(child: transactionStatusChip(t.status)),
                const SizedBox(height: 16),
                Semantics(
                  header: true,
                  label: '${t.type.label}, ${Formatters.fcfa(t.amount)}',
                  excludeSemantics: true,
                  child: Column(
                    children: <Widget>[
                      Text(
                        t.type.label,
                        style: const TextStyle(color: AppColors.mist, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        Formatters.fcfa(t.amount),
                        style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 32),
                _Row(label: 'Expéditeur', value: t.sender?.name ?? '-', sub: t.sender?.identifier),
                _Row(label: 'Bénéficiaire', value: t.beneficiary?.name ?? '-', sub: t.beneficiary?.identifier),
                _Row(label: 'Montant', value: Formatters.fcfa(t.amount)),
                _Row(label: 'Frais', value: Formatters.fcfa(t.fee)),
                if (!t.incoming)
                  _Row(label: 'Total débité', value: Formatters.fcfa(t.total), bold: true),
                _Row(label: 'Date et heure', value: Formatters.dateTime(t.createdAt)),
                _Row(label: 'Réseau', value: t.network.isEmpty ? '-' : t.network),
                _Row(label: 'Référence', value: t.reference),
                _Row(label: 'Statut', value: t.status.label),
              ],
            ),
          ),
          if (t.status == TransactionStatus.pending) ...<Widget>[
            const SizedBox(height: 12),
            const InlineBanner(
              kind: StatusKind.pending,
              message: 'Cette opération est en attente de traitement. Son statut sera mis à jour automatiquement.',
            ),
          ],
          const SizedBox(height: 20),
          AppButton(
            label: 'Partager',
            icon: Icons.share_outlined,
            onPressed: () => _share(context),
          ),
          const SizedBox(height: 12),
          AppButton(
            label: 'Télécharger',
            icon: Icons.download_outlined,
            variant: AppButtonVariant.secondary,
            onPressed: () => _download(context),
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: onDone,
              child: const Text('Terminer'),
            ),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Text(
              AppConfig.appName,
              style: TextStyle(color: AppColors.mist, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, this.sub, this.bold = false});

  final String label;
  final String value;
  final String? sub;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final hasSub = sub != null && sub!.isNotEmpty;
    return Semantics(
      container: true,
      label: '$label : $value${hasSub ? ', $sub' : ''}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(label, style: const TextStyle(color: AppColors.mist)),
            const SizedBox(width: 16),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Text(
                    value,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
                    ),
                  ),
                  if (hasSub)
                    Text(
                      sub!,
                      textAlign: TextAlign.end,
                      style: const TextStyle(color: AppColors.mist, fontSize: 13),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
