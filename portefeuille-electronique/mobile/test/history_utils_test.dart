import 'package:flutter_test/flutter_test.dart';
import 'package:portefeuille_electronique/features/transactions/domain/history_utils.dart';
import 'package:portefeuille_electronique/features/transactions/domain/month_summary.dart';
import 'package:portefeuille_electronique/features/transactions/domain/recent_beneficiary.dart';
import 'package:portefeuille_electronique/features/transactions/domain/transaction.dart';

Transaction _tx({
  required String id,
  required DateTime createdAt,
  String type = 'transfer',
  String direction = 'out',
  String amount = '1000.00',
  String fee = '0.00',
  String status = 'success',
  String? beneficiaryName,
  String? beneficiaryId,
}) {
  return Transaction.fromJson(<String, dynamic>{
    'id': id,
    'reference': 'PE-$id',
    'type': type,
    'direction': direction,
    'amount': amount,
    'fee': fee,
    'status': status,
    'created_at': createdAt.toUtc().toIso8601String(),
    'network': 'Portefeuille (interne)',
    if (beneficiaryId != null)
      'beneficiary': <String, dynamic>{
        'name': beneficiaryName ?? '',
        'identifier': beneficiaryId,
      },
    'counterpart_name': beneficiaryName ?? '',
  });
}

void main() {
  test('groupByDay regroupe par jour local, jours récents d\'abord', () {
    final d1 = DateTime(2026, 11, 28, 9);
    final d1b = DateTime(2026, 11, 28, 18);
    final d2 = DateTime(2026, 11, 27, 12);
    final groups = groupByDay(<Transaction>[
      _tx(id: 'b', createdAt: d2),
      _tx(id: 'a', createdAt: d1),
      _tx(id: 'c', createdAt: d1b),
    ]);
    expect(groups.length, 2);
    expect(groups.first.day, DateTime(2026, 11, 28));
    expect(groups.first.items.map((t) => t.id), <String>['a', 'c']);
    expect(groups.last.day, DateTime(2026, 11, 27));
    expect(groups.last.items.single.id, 'b');
  });

  test('filterTransactions cherche dans titre, référence et contrepartie', () {
    final items = <Transaction>[
      _tx(
        id: '1',
        createdAt: DateTime(2026, 11, 28),
        beneficiaryName: 'Carine Eyenga',
        beneficiaryId: '+237650112233',
      ),
      _tx(id: '2', createdAt: DateTime(2026, 11, 27), type: 'recharge', direction: 'in'),
    ];
    expect(filterTransactions(items, 'carine').length, 1);
    expect(filterTransactions(items, '650112').length, 1);
    expect(filterTransactions(items, 'PE-2').single.id, '2');
    expect(filterTransactions(items, '  ').length, 2);
    expect(filterTransactions(items, 'zzz'), isEmpty);
  });

  test('MonthSummary ne compte que les opérations validées du mois', () {
    final now = DateTime(2026, 11, 28, 12);
    final summary = MonthSummary.compute(<Transaction>[
      _tx(id: '1', createdAt: DateTime(2026, 11, 3, 10), type: 'recharge', direction: 'in', amount: '20000.00'),
      _tx(id: '2', createdAt: DateTime(2026, 11, 5, 10), amount: '5000.00', fee: '250.00'),
      _tx(id: '3', createdAt: DateTime(2026, 11, 6, 10), amount: '9999.00', status: 'pending'),
      _tx(id: '4', createdAt: DateTime(2026, 10, 30, 10), amount: '7000.00'),
    ], now);
    expect(summary.inflow, 20000.0);
    expect(summary.outflow, 5250.0);
  });

  test('RecentBeneficiary dédoublonne et garde l\'ordre récent', () {
    final list = RecentBeneficiary.fromTransactions(<Transaction>[
      _tx(id: '1', createdAt: DateTime(2026, 11, 1), beneficiaryName: 'Ancien', beneficiaryId: '+237650000001'),
      _tx(id: '2', createdAt: DateTime(2026, 11, 20), beneficiaryName: 'Carine', beneficiaryId: '+237650112233'),
      _tx(id: '3', createdAt: DateTime(2026, 11, 10), beneficiaryName: 'Carine', beneficiaryId: '+237650112233'),
      _tx(id: '4', createdAt: DateTime(2026, 11, 25), direction: 'in', beneficiaryName: 'Reçu', beneficiaryId: '+237650999999'),
    ]);
    expect(list.map((b) => b.identifier), <String>['+237650112233', '+237650000001']);
    expect(list.first.displayName, 'Carine');
  });
}
