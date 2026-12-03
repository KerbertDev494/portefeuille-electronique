import '../../../core/utils/formatters.dart';

class Wallet {
  const Wallet({required this.balance, required this.currency, this.updatedAt});

  factory Wallet.fromJson(Map<String, dynamic> json) {
    return Wallet(
      balance: Formatters.parseDecimal(json['balance']),
      currency: (json['currency'] ?? 'XAF').toString(),
      updatedAt: json['updated_at'] == null
          ? null
          : DateTime.tryParse(json['updated_at'].toString()),
    );
  }

  final double balance;
  final String currency;
  final DateTime? updatedAt;
}
