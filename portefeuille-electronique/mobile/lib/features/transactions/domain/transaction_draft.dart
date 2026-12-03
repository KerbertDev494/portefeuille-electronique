import 'package:equatable/equatable.dart';

import 'transaction.dart';

/// Modes de paiement proposés.
class PaymentMethod {
  const PaymentMethod(this.value, this.label);

  final String value;
  final String label;

  static const PaymentMethod orangeMoney =
      PaymentMethod('orange_money', 'Orange Money');
  static const PaymentMethod mtnMomo = PaymentMethod('mtn_momo', 'MTN Mobile Money');
  static const PaymentMethod card = PaymentMethod('card', 'Carte bancaire');

  static const List<PaymentMethod> recharge = <PaymentMethod>[
    orangeMoney,
    mtnMomo,
    card,
  ];
  static const List<PaymentMethod> withdrawal = <PaymentMethod>[
    orangeMoney,
    mtnMomo,
  ];

  static String labelOf(String? value) {
    for (final m in <PaymentMethod>[orangeMoney, mtnMomo, card]) {
      if (m.value == value) return m.label;
    }
    return value ?? '';
  }
}

/// Opération saisie, en attente de confirmation par PIN.
class TransactionDraft extends Equatable {
  const TransactionDraft({
    required this.kind,
    required this.amount,
    this.method,
    this.recipient,
    this.phone,
  });

  final TransactionType kind;
  final int amount;
  final String? method;
  final String? recipient;
  final String? phone;

  String get title {
    switch (kind) {
      case TransactionType.recharge:
        return 'Recharge du portefeuille';
      case TransactionType.transfer:
        return 'Envoi d\'argent';
      case TransactionType.withdrawal:
        return 'Demande de retrait';
      case TransactionType.reversal:
      case TransactionType.unknown:
        return 'Opération';
    }
  }

  @override
  List<Object?> get props => <Object?>[kind, amount, method, recipient, phone];
}

/// Arguments de GET transactions/quote.
class QuoteArgs extends Equatable {
  const QuoteArgs({required this.type, required this.amount});

  final String type;
  final int amount;

  @override
  List<Object?> get props => <Object?>[type, amount];
}
