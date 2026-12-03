import 'package:equatable/equatable.dart';

import '../../../core/network/json_helpers.dart';
import '../../../core/utils/formatters.dart';
import '../../transactions/domain/transaction.dart';

int _asInt(Object? value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString().trim() ?? '') ?? 0;
}

DateTime? _asDate(Object? value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString());
}

/// GET admin/stats.
class AdminStats extends Equatable {
  const AdminStats({
    required this.operationsToday,
    required this.volumeToday,
    required this.activeAccounts,
    required this.pendingOperations,
  });

  factory AdminStats.fromJson(Map<String, dynamic> json) {
    return AdminStats(
      operationsToday: _asInt(json['operations_today']),
      volumeToday: Formatters.parseDecimal(json['volume_today']),
      activeAccounts: _asInt(json['active_accounts']),
      pendingOperations: _asInt(json['pending_operations']),
    );
  }

  final int operationsToday;
  final double volumeToday;
  final int activeAccounts;
  final int pendingOperations;

  @override
  List<Object?> get props =>
      <Object?>[operationsToday, volumeToday, activeAccounts, pendingOperations];
}

/// Statuts de compte connus (valeurs de l'API).
class AdminUserStatus {
  AdminUserStatus._();

  static const String active = 'active';
  static const String blocked = 'blocked';
  static const String pending = 'pending';

  static String label(String status) {
    switch (status) {
      case active:
        return 'Actif';
      case blocked:
        return 'Bloqué';
      case pending:
        return 'En attente';
      default:
        return status.isEmpty ? 'Inconnu' : status;
    }
  }
}

/// Élément de GET admin/users.
class AdminUser extends Equatable {
  const AdminUser({
    required this.id,
    required this.identifier,
    required this.fullName,
    required this.status,
    required this.balance,
    this.role = 'user',
    this.createdAt,
  });

  factory AdminUser.fromJson(Map<String, dynamic> json) {
    return AdminUser(
      id: (json['id'] ?? '').toString(),
      identifier: (json['identifier'] ?? '').toString(),
      fullName: (json['full_name'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      balance: Formatters.parseDecimal(json['balance']),
      role: (json['role'] ?? 'user').toString(),
      createdAt: _asDate(json['created_at']),
    );
  }

  final String id;
  final String identifier;
  final String fullName;
  final String status;
  final double balance;
  final String role;
  final DateTime? createdAt;

  bool get isBlocked => status == AdminUserStatus.blocked;
  bool get isAdmin => role == 'admin';

  /// Nom à afficher (identifiant si le nom est vide).
  String get displayName => fullName.isEmpty ? identifier : fullName;

  @override
  List<Object?> get props =>
      <Object?>[id, identifier, fullName, status, balance, role, createdAt];
}

/// Élément de GET admin/transactions (sans `direction`).
class AdminTransaction extends Equatable {
  const AdminTransaction({
    required this.id,
    required this.reference,
    required this.type,
    required this.amount,
    required this.fee,
    required this.status,
    required this.createdAt,
    this.method = '',
    this.sender,
    this.beneficiary,
  });

  factory AdminTransaction.fromJson(Map<String, dynamic> json) {
    Party? party(Object? raw) {
      if (raw is Map) return Party.fromJson(asJsonMap(raw));
      return null;
    }

    return AdminTransaction(
      id: (json['id'] ?? '').toString(),
      reference: (json['reference'] ?? '').toString(),
      type: TransactionType.parse(json['type']?.toString()),
      amount: Formatters.parseDecimal(json['amount']),
      fee: Formatters.parseDecimal(json['fee']),
      status: TransactionStatus.parse(json['status']?.toString()),
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      method: (json['method'] ?? '').toString(),
      sender: party(json['sender']),
      beneficiary: party(json['beneficiary']),
    );
  }

  final String id;
  final String reference;
  final TransactionType type;
  final double amount;
  final double fee;
  final TransactionStatus status;
  final DateTime createdAt;
  final String method;
  final Party? sender;
  final Party? beneficiary;

  /// Seuls les retraits en attente peuvent être approuvés ou rejetés.
  bool get isPendingWithdrawal =>
      type == TransactionType.withdrawal &&
      status == TransactionStatus.pending;

  @override
  List<Object?> get props => <Object?>[
        id,
        reference,
        type,
        amount,
        fee,
        status,
        createdAt,
        method,
        sender,
        beneficiary,
      ];
}

/// Élément de GET admin/settings.
class AdminSetting extends Equatable {
  const AdminSetting({
    required this.name,
    required this.value,
    required this.description,
  });

  factory AdminSetting.fromJson(Map<String, dynamic> json) {
    return AdminSetting(
      name: (json['name'] ?? '').toString(),
      value: _asInt(json['value']),
      description: (json['description'] ?? '').toString(),
    );
  }

  final String name;
  final int value;
  final String description;

  @override
  List<Object?> get props => <Object?>[name, value, description];
}

/// Élément de GET admin/audit-logs.
class AuditLogEntry extends Equatable {
  const AuditLogEntry({
    required this.id,
    required this.actor,
    required this.action,
    required this.objectType,
    required this.objectId,
    required this.details,
    this.createdAt,
  });

  factory AuditLogEntry.fromJson(Map<String, dynamic> json) {
    return AuditLogEntry(
      id: (json['id'] ?? '').toString(),
      actor: (json['actor'] ?? '').toString(),
      action: (json['action'] ?? '').toString(),
      objectType: (json['object_type'] ?? '').toString(),
      objectId: (json['object_id'] ?? '').toString(),
      details: json['details'] is Map ? asJsonMap(json['details']) : null,
      createdAt: _asDate(json['created_at']),
    );
  }

  final String id;
  final String actor;
  final String action;
  final String objectType;
  final String objectId;
  final Map<String, dynamic>? details;
  final DateTime? createdAt;

  /// "clé : valeur, clé : valeur" ; chaîne vide s'il n'y a pas de détails.
  String get detailsText {
    final d = details;
    if (d == null || d.isEmpty) return '';
    return d.entries.map((e) => '${e.key} : ${e.value}').join(', ');
  }

  @override
  List<Object?> get props =>
      <Object?>[id, actor, action, objectType, objectId, details, createdAt];
}

/// Libellé français d'une action du journal (valeur brute en repli).
String auditActionLabel(String action) {
  switch (action) {
    case 'register':
      return 'Inscription';
    case 'verify':
      return 'Compte vérifié';
    case 'pin_set':
      return 'PIN défini';
    case 'login_success':
      return 'Connexion réussie';
    case 'login_failed':
      return 'Échec de connexion';
    case 'pin_locked':
      return 'Compte verrouillé (PIN)';
    case 'password_changed':
      return 'Mot de passe modifié';
    case 'pin_changed':
      return 'PIN modifié';
    case 'profile_updated':
      return 'Profil modifié';
    case 'recharge':
      return 'Recharge';
    case 'transfer':
      return 'Transfert';
    case 'withdrawal':
      return 'Demande de retrait';
    case 'withdrawal_approved':
      return 'Retrait approuvé';
    case 'withdrawal_rejected':
      return 'Retrait rejeté';
    case 'account_blocked':
      return 'Compte bloqué';
    case 'account_unblocked':
      return 'Compte débloqué';
    case 'setting_changed':
      return 'Paramètre modifié';
    default:
      return action;
  }
}
