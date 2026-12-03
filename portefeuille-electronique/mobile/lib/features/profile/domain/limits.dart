import '../../../core/utils/formatters.dart';

/// Plafonds et frais (GET /me/limits).
class Limits {
  const Limits({
    required this.perTransaction,
    required this.perDay,
    required this.usedToday,
    required this.maxBalance,
    this.feeTransfer,
    this.feeWithdrawal,
    this.feeRecharge,
  });

  factory Limits.fromJson(Map<String, dynamic> json) {
    final fees = json['fees'];
    double? fee(String key) {
      if (fees is! Map) return null;
      final v = fees[key];
      if (v is num || v is String) return Formatters.parseDecimal(v);
      return null;
    }

    return Limits(
      perTransaction: Formatters.parseDecimal(json['per_transaction']),
      perDay: Formatters.parseDecimal(json['per_day']),
      usedToday: Formatters.parseDecimal(json['used_today']),
      maxBalance: Formatters.parseDecimal(json['max_balance']),
      feeTransfer: fee('transfer'),
      feeWithdrawal: fee('withdrawal'),
      feeRecharge: fee('recharge'),
    );
  }

  final double perTransaction;
  final double perDay;
  final double usedToday;
  final double maxBalance;
  final double? feeTransfer;
  final double? feeWithdrawal;
  final double? feeRecharge;
}
