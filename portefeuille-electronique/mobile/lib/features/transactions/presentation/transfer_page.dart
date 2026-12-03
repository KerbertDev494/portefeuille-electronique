import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/validators.dart';
import '../../../core/widgets/amount_field.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_chip.dart';
import '../domain/transaction.dart';
import '../domain/transaction_draft.dart';

/// Saisie d'un transfert (bénéficiaire + montant).
class TransferPage extends StatefulWidget {
  const TransferPage({super.key, this.initialRecipient});

  /// Bénéficiaire prérempli (ex. depuis « Bénéficiaires récents »).
  final String? initialRecipient;

  @override
  State<TransferPage> createState() => _TransferPageState();
}

class _TransferPageState extends State<TransferPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _recipient =
      TextEditingController(text: widget.initialRecipient);
  final _amount = TextEditingController();

  @override
  void dispose() {
    _recipient.dispose();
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
        kind: TransactionType.transfer,
        amount: amount,
        recipient: _recipient.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Envoyer de l\'argent')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: <Widget>[
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  AppTextField(
                    controller: _recipient,
                    label: 'Bénéficiaire (téléphone ou e-mail)',
                    hint: '+237650112233',
                    prefixIcon: Icons.person_outline,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: Validators.identifier,
                  ),
                  const SizedBox(height: 16),
                  AmountField(controller: _amount),
                ],
              ),
            ),
            const SizedBox(height: 8),
            QuickAmounts(
              onSelected: (v) => setState(() => _amount.text = v.toString()),
            ),
            const SizedBox(height: 20),
            const InlineBanner(
              kind: StatusKind.info,
              message:
                  'Le bénéficiaire doit avoir un compte. Les frais vous seront présentés avant la confirmation.',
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
