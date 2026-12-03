import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/validators.dart';
import '../../../core/widgets/amount_field.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/option_tile.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_chip.dart';
import '../domain/transaction.dart';
import '../domain/transaction_draft.dart';

/// Demande de retrait vers un compte Mobile Money.
class WithdrawPage extends StatefulWidget {
  const WithdrawPage({super.key});

  @override
  State<WithdrawPage> createState() => _WithdrawPageState();
}

class _WithdrawPageState extends State<WithdrawPage> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _phone = TextEditingController();
  PaymentMethod _method = PaymentMethod.orangeMoney;

  @override
  void dispose() {
    _amount.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _next() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final amount = Validators.parseAmount(_amount.text);
    if (amount == null) return;
    context.push(
      '/confirm',
      extra: TransactionDraft(
        kind: TransactionType.withdrawal,
        amount: amount,
        method: _method.value,
        phone: _phone.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Retirer')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: <Widget>[
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  AmountField(controller: _amount),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _phone,
                    label: 'Numéro de réception',
                    hint: '+237677123456',
                    prefixIcon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.done,
                    validator: Validators.phone,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            QuickAmounts(
              onSelected: (v) => setState(() => _amount.text = v.toString()),
            ),
            const SizedBox(height: 20),
            Semantics(
              header: true,
              child: const Text(
                'Réseau',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 10),
            for (final m in PaymentMethod.withdrawal) ...<Widget>[
              OptionTile(
                title: m.label,
                icon: Icons.smartphone,
                selected: _method == m,
                onTap: () => setState(() => _method = m),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 6),
            const InlineBanner(
              kind: StatusKind.pending,
              message:
                  'Votre demande restera « En attente » jusqu\'à son traitement par un administrateur.',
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
