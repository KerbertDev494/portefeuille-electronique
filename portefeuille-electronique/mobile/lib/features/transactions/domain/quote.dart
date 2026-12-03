import '../../../core/utils/formatters.dart';

/// Frais calculés avant confirmation (GET transactions/quote).
class Quote {
  const Quote({required this.amount, required this.fee, required this.total});

  factory Quote.fromJson(Map<String, dynamic> json) {
    return Quote(
      amount: Formatters.parseDecimal(json['amount']),
      fee: Formatters.parseDecimal(json['fee']),
      total: Formatters.parseDecimal(json['total']),
    );
  }

  final double amount;
  final double fee;
  final double total;
}
