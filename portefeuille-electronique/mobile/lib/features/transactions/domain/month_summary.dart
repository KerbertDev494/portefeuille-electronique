import 'transaction.dart';

/// Entrées / sorties du mois en cours, calculées sur des transactions chargées.
class MonthSummary {
  const MonthSummary({required this.inflow, required this.outflow});

  /// Somme des opérations entrantes validées.
  final double inflow;

  /// Somme des opérations sortantes validées (frais inclus).
  final double outflow;

  static const MonthSummary empty = MonthSummary(inflow: 0, outflow: 0);

  /// Ne compte que les opérations `success` du mois de [now] (heure locale).
  factory MonthSummary.compute(List<Transaction> items, DateTime now) {
    var inflow = 0.0;
    var outflow = 0.0;
    for (final t in items) {
      if (t.status != TransactionStatus.success) continue;
      final d = t.createdAt.toLocal();
      if (d.year != now.year || d.month != now.month) continue;
      if (t.incoming) {
        inflow += t.amount;
      } else {
        outflow += t.total;
      }
    }
    return MonthSummary(inflow: inflow, outflow: outflow);
  }
}
