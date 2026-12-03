import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/validators.dart';
import '../../../core/widgets/amount_field.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/option_tile.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_chip.dart';
import '../domain/transaction.dart';
import '../domain/transaction_draft.dart';

/// Saisie d'une recharge (montant + mode de paiement).
class RechargePage extends StatefulWidget {
  const RechargePage({super.key});

  @override
  State<RechargePage> createState() => _RechargePageState();
}

class _RechargePageState extends State<RechargePage> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  PaymentMethod _method = PaymentMethod.orangeMoney;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _next() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final amount = Validators.parseAmount(_amount.text);
    if (amount == null) return;
    context.push(
      '/confirm',
      extra: TransactionDraft(
        kind: TransactionType.recharge,
        amount: amount,
        method: _method.value,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recharger')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: <Widget>[
            Form(
              key: _formKey,
              child: AmountField(controller: _amount),
            ),
            const SizedBox(height: 8),
            QuickAmounts(
              onSelected: (v) => setState(() => _amount.text = v.toString()),
            ),
            const SizedBox(height: 20),
            Semantics(
              header: true,
              child: const Text(
                'Mode de paiement',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 10),
            for (final m in PaymentMethod.recharge) ...<Widget>[
              OptionTile(
                title: m.label,
                icon: m == PaymentMethod.card
                    ? Icons.credit_card
                    : Icons.smartphone,
                selected: _method == m,
                onTap: () => setState(() => _method = m),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 6),
            const InlineBanner(
              kind: StatusKind.info,
              message: 'Les frais éventuels vous seront présentés avant la confirmation.',
            ),
            const SizedBox(height: 20),
            AppButton(
              label: 'Continuer',
              icon: Icons.arrow_forward,
              onPressed: _next,
            ),
          ],
        ),
      ),
    );
  }
}
