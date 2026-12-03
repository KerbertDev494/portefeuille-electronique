import 'package:equatable/equatable.dart';

import '../../../core/network/json_helpers.dart';
import '../../../core/utils/formatters.dart';

enum TransactionType {
  recharge,
  transfer,
  withdrawal,
  reversal,
  unknown;

  static TransactionType parse(String? value) {
    switch (value) {
      case 'recharge':
        return TransactionType.recharge;
      case 'transfer':
        return TransactionType.transfer;
      case 'withdrawal':
        return TransactionType.withdrawal;
      case 'reversal':
        return TransactionType.reversal;
      default:
        return TransactionType.unknown;
    }
  }

  /// Valeur attendue par l'API.
  String get apiValue => name;

  String get label {
    switch (this) {
      case TransactionType.recharge:
        return 'Recharge';
      case TransactionType.transfer:
        return 'Transfert';
      case TransactionType.withdrawal:
        return 'Retrait';
      case TransactionType.reversal:
        return 'Remboursement';
      case TransactionType.unknown:
        return 'Opération';
    }
  }
}

enum TransactionStatus {
  pending,
  success,
  failed,
  unknown;

  static TransactionStatus parse(String? value) {
    switch (value) {
      case 'pending':
        return TransactionStatus.pending;
      case 'success':
        return TransactionStatus.success;
      case 'failed':
        return TransactionStatus.failed;
      default:
        return TransactionStatus.unknown;
    }
  }

  String get label {
    switch (this) {
      case TransactionStatus.pending:
        return 'En attente';
      case TransactionStatus.success:
        return 'Validée';
      case TransactionStatus.failed:
        return 'Échouée';
      case TransactionStatus.unknown:
        return 'Inconnu';
    }
  }
}

/// Expéditeur ou bénéficiaire.
class Party extends Equatable {
  const Party({required this.name, required this.identifier});

  factory Party.fromJson(Map<String, dynamic> json) {
    return Party(
      name: (json['name'] ?? '').toString(),
      identifier: (json['identifier'] ?? '').toString(),
    );
  }

  final String name;
  final String identifier;

  /// "Nom (numéro)" ou seulement le nom.
  String get display => identifier.isEmpty ? name : '$name ($identifier)';

  @override
  List<Object?> get props => <Object?>[name, identifier];
}

class Transaction extends Equatable {
  const Transaction({
    required this.id,
    required this.reference,
    required this.type,
    required this.incoming,
    required this.amount,
    required this.fee,
    required this.status,
    required this.createdAt,
    required this.network,
    this.sender,
    this.beneficiary,
    this.counterpartName = '',
  });

  factory Transaction.fromJson(Map<String, dynamic> json) {
    Party? party(Object? raw) {
      if (raw is Map) return Party.fromJson(asJsonMap(raw));
      return null;
    }

    return Transaction(
      id: (json['id'] ?? '').toString(),
      reference: (json['reference'] ?? '').toString(),
      type: TransactionType.parse(json['type']?.toString()),
      incoming: json['direction']?.toString() == 'in',
      amount: Formatters.parseDecimal(json['amount']),
      fee: Formatters.parseDecimal(json['fee']),
      status: TransactionStatus.parse(json['status']?.toString()),
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      network: (json['network'] ?? '').toString(),
      sender: party(json['sender']),
      beneficiary: party(json['beneficiary']),
      counterpartName: (json['counterpart_name'] ?? '').toString(),
    );
  }

  final String id;
  final String reference;
  final TransactionType type;

  /// `direction == "in"` : relatif à l'utilisateur connecté.
  final bool incoming;
  final double amount;
  final double fee;
  final TransactionStatus status;
  final DateTime createdAt;
  final String network;
  final Party? sender;
  final Party? beneficiary;
  final String counterpartName;

  /// Montant total débité (montant + frais) pour une opération sortante.
  double get total => incoming ? amount : amount + fee;

  /// Titre court pour les listes.
  String get title {
    final who = counterpartName.isEmpty ? '' : counterpartName;
    switch (type) {
      case TransactionType.transfer:
        if (who.isEmpty) return incoming ? 'Transfert reçu' : 'Transfert envoyé';
        return incoming ? 'Reçu de $who' : 'Envoyé à $who';
      case TransactionType.recharge:
        return network.isEmpty ? 'Recharge' : 'Recharge ($network)';
      case TransactionType.withdrawal:
        return network.isEmpty ? 'Retrait' : 'Retrait ($network)';
      case TransactionType.reversal:
        return 'Remboursement';
      case TransactionType.unknown:
        return 'Opération';
    }
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        reference,
        type,
        incoming,
        amount,
        fee,
        status,
        createdAt,
        network,
        sender,
        beneficiary,
        counterpartName,
      ];
}
