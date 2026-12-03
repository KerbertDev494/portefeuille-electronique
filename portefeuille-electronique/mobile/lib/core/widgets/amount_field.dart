import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/formatters.dart';
import '../utils/validators.dart';
import 'app_text_field.dart';

/// Champ de montant entier en FCFA.
class AmountField extends StatelessWidget {
  const AmountField({
    super.key,
    required this.controller,
    this.label = 'Montant',
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      controller: controller,
      label: label,
      hint: '0',
      suffixText: Formatters.currencyLabel,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.next,
      maxLength: 9,
      inputFormatters: <TextInputFormatter>[
        FilteringTextInputFormatter.digitsOnly,
      ],
      validator: Validators.amount,
      onChanged: onChanged,
    );
  }
}

/// Montants rapides.
class QuickAmounts extends StatelessWidget {
  const QuickAmounts({
    super.key,
    required this.onSelected,
    this.values = const <int>[1000, 5000, 10000, 25000],
  });

  final ValueChanged<int> onSelected;
  final List<int> values;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: <Widget>[
        for (final v in values)
          ActionChip(
            label: Text(Formatters.fcfa(v)),
            onPressed: () => onSelected(v),
          ),
      ],
    );
  }
}
