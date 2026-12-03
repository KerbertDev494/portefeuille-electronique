import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/pin_pad.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_chip.dart';
import '../domain/transaction.dart';
import '../domain/transaction_draft.dart';
import '../data/transactions_repository.dart';
import 'transactions_providers.dart';

/// Récapitulatif (frais via /quote) + PIN + confirmation.
class ConfirmPage extends ConsumerStatefulWidget {
  const ConfirmPage({super.key, required this.draft});

  final TransactionDraft draft;

  @override
  ConsumerState<ConfirmPage> createState() => _ConfirmPageState();
}

class _ConfirmPageState extends ConsumerState<ConfirmPage> {
  static const Uuid _uuid = Uuid();

  String _pin = '';
  bool _submitting = false;
  bool _locked = false;
  String? _error;

  /// Une clé par tentative de confirmation ; conservée tant que le résultat
  /// est incertain (réseau / 5xx) pour ne jamais débiter deux fois.
  String _idempotencyKey = _uuid.v4();

  QuoteArgs get _quoteArgs =>
      QuoteArgs(type: widget.draft.kind.apiValue, amount: widget.draft.amount);

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final tx = await ref.read(transactionsRepositoryProvider).submit(
            widget.draft,
            pin: _pin,
            idempotencyKey: _idempotencyKey,
          );
      if (!mounted) return;
      refreshAfterOperation(ref);
      context.go('/receipt/${tx.id}', extra: tx);
    } on ApiException catch (e) {
      if (!mounted) return;
      final definitive = !e.isNetwork && (e.statusCode ?? 0) < 500;
      setState(() {
        _submitting = false;
        _pin = '';
        _error = e.message;
        _locked = e.isAccountLocked;
        if (definitive) _idempotencyKey = _uuid.v4();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _pin = '';
        _error = 'Une erreur inattendue est survenue. Vérifiez votre historique avant de réessayer.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final quote = ref.watch(quoteProvider(_quoteArgs));
    final canSubmit = quote.hasValue &&
        _pin.length == AppConfig.pinLength &&
        !_submitting &&
        !_locked;

    return Scaffold(
      appBar: AppBar(title: const Text('Confirmer')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: <Widget>[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    draft.title,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  if (draft.recipient != null)
                    _SummaryRow(label: 'Bénéficiaire', value: draft.recipient!),
                  if (draft.method != null)
                    _SummaryRow(
                      label: draft.kind == TransactionType.recharge
                          ? 'Mode de paiement'
                          : 'Réseau',
                      value: PaymentMethod.labelOf(draft.method),
                    ),
                  if (draft.phone != null)
                    _SummaryRow(label: 'Numéro', value: draft.phone!),
                  _SummaryRow(label: 'Montant', value: Formatters.fcfa(draft.amount)),
                  quote.when(
                    loading: () => const _SummaryRow(label: 'Frais', value: 'Calcul en cours…'),
                    error: (e, _) => const _SummaryRow(label: 'Frais', value: 'Indisponibles'),
                    data: (q) => Column(
                      children: <Widget>[
                        _SummaryRow(label: 'Frais', value: Formatters.fcfa(q.fee)),
                        const Divider(height: 24),
                        _SummaryRow(
                          label: draft.kind == TransactionType.recharge
                              ? 'Total à payer'
                              : 'Total débité',
                          value: Formatters.fcfa(q.total),
                          bold: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (quote.hasError) ...<Widget>[
              const SizedBox(height: 12),
              InlineBanner(
                message: quote.error is ApiException
                    ? (quote.error! as ApiException).message
                    : 'Impossible de calculer les frais.',
              ),
              const SizedBox(height: 8),
              AppButton(
                label: 'Recalculer les frais',
                icon: Icons.refresh,
                variant: AppButtonVariant.secondary,
                onPressed: () => ref.invalidate(quoteProvider(_quoteArgs)),
              ),
            ],
            const SizedBox(height: 24),
            Semantics(
              header: true,
              child: const Center(
                child: Text(
                  'Saisissez votre code PIN pour confirmer',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: PinPad(
                value: _pin,
                enabled: !_submitting && !_locked,
                onChanged: (v) => setState(() {
                  _pin = v;
                  _error = null;
                }),
              ),
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: 16),
              InlineBanner(
                message: _error!,
                kind: _locked ? StatusKind.pending : StatusKind.failed,
              ),
            ],
            const SizedBox(height: 20),
            AppButton(
              label: 'Confirmer',
              icon: Icons.lock_outline,
              loading: _submitting,
              onPressed: canSubmit ? _submit : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value, this.bold = false});

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final weight = bold ? FontWeight.w800 : FontWeight.w600;
    return Semantics(
      container: true,
      label: '$label : $value',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(label, style: const TextStyle(color: AppColors.mist)),
            const SizedBox(width: 16),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: TextStyle(fontWeight: weight, fontSize: bold ? 17 : 15),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
