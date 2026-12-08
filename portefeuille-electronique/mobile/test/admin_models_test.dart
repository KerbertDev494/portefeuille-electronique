import 'package:flutter_test/flutter_test.dart';
import 'package:portefeuille_electronique/features/admin/domain/admin_models.dart';

void main() {
  test('parse GET admin/stats', () {
    final stats = AdminStats.fromJson(<String, dynamic>{
      'operations_today': 12,
      'volume_today': '125500.00',
      'active_accounts': 340,
      'pending_operations': 3,
    });
    expect(stats.operationsToday, 12);
    expect(stats.volumeToday, 125500.0);
    expect(stats.activeAccounts, 340);
    expect(stats.pendingOperations, 3);
  });

  test('stats tolère des valeurs manquantes ou en chaîne', () {
    final stats = AdminStats.fromJson(<String, dynamic>{
      'operations_today': '7',
    });
    expect(stats.operationsToday, 7);
    expect(stats.volumeToday, 0.0);
    expect(stats.activeAccounts, 0);
    expect(stats.pendingOperations, 0);
  });

  test('parse un utilisateur et un paramètre admin', () {
    final user = AdminUser.fromJson(<String, dynamic>{
      'id': 'u1',
      'identifier': '+237677123456',
      'full_name': 'Aïcha Mbarga',
      'status': 'blocked',
      'balance': '2500.00',
      'created_at': '2026-11-01T08:00:00Z',
    });
    expect(user.isBlocked, isTrue);
    expect(user.isAdmin, isFalse);
    expect(user.balance, 2500.0);
    expect(AdminUserStatus.label(user.status), 'Bloqué');

    final setting = AdminSetting.fromJson(<String, dynamic>{
      'name': 'fee_transfer_per_thousand',
      'value': 3,
      'description': 'Tarif de transfert par 1 000 FCFA',
    });
    expect(setting.value, 3);
    expect(auditActionLabel('withdrawal_rejected'), 'Retrait rejeté');
    expect(auditActionLabel('inconnue'), 'inconnue');
  });

  test('un retrait en attente est traitable, pas un transfert', () {
    AdminTransaction tx(String type, String status) =>
        AdminTransaction.fromJson(<String, dynamic>{
          'id': 'a',
          'reference': 'PE-1',
          'type': type,
          'amount': '1000.00',
          'fee': '0.00',
          'status': status,
          'created_at': '2026-11-28T09:12:00Z',
        });
    expect(tx('withdrawal', 'pending').isPendingWithdrawal, isTrue);
    expect(tx('withdrawal', 'success').isPendingWithdrawal, isFalse);
    expect(tx('transfer', 'pending').isPendingWithdrawal, isFalse);
  });
}
