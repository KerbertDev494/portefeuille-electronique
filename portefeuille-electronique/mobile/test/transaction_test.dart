import 'package:flutter_test/flutter_test.dart';
import 'package:portefeuille_electronique/features/transactions/domain/transaction.dart';

void main() {
  final json = <String, dynamic>{
    'id': 'a3f1c0de-0000-4000-8000-000000000001',
    'reference': 'PE-261128-004821',
    'type': 'transfer',
    'direction': 'out',
    'amount': '20000.00',
    'fee': '250.00',
    'status': 'success',
    'created_at': '2026-11-28T09:12:00Z',
    'network': 'Portefeuille (interne)',
    'sender': <String, dynamic>{'name': 'Aïcha Mbarga', 'identifier': '+237677123456'},
    'beneficiary': <String, dynamic>{'name': 'Carine Eyenga', 'identifier': '+237650112233'},
    'counterpart_name': 'Carine Eyenga',
  };

  test('parse une transaction complète', () {
    final t = Transaction.fromJson(json);
    expect(t.reference, 'PE-261128-004821');
    expect(t.type, TransactionType.transfer);
    expect(t.incoming, isFalse);
    expect(t.amount, 20000.0);
    expect(t.fee, 250.0);
    expect(t.total, 20250.0);
    expect(t.status, TransactionStatus.success);
    expect(t.createdAt.toUtc(), DateTime.utc(2026, 11, 28, 9, 12));
    expect(t.network, 'Portefeuille (interne)');
    expect(t.sender?.name, 'Aïcha Mbarga');
    expect(t.beneficiary?.identifier, '+237650112233');
    expect(t.title, 'Envoyé à Carine Eyenga');
  });

  test('direction entrante : total = montant', () {
    final t = Transaction.fromJson(<String, dynamic>{
      ...json,
      'direction': 'in',
      'type': 'recharge',
      'status': 'pending',
    });
    expect(t.incoming, isTrue);
    expect(t.total, 20000.0);
    expect(t.type, TransactionType.recharge);
    expect(t.status, TransactionStatus.pending);
    expect(t.status.label, 'En attente');
  });

  test('champs manquants et valeurs inconnues sans exception', () {
    final t = Transaction.fromJson(<String, dynamic>{
      'id': 'x',
      'type': 'zzz',
      'status': 'weird',
    });
    expect(t.type, TransactionType.unknown);
    expect(t.status, TransactionStatus.unknown);
    expect(t.sender, isNull);
    expect(t.amount, 0.0);
  });
}
