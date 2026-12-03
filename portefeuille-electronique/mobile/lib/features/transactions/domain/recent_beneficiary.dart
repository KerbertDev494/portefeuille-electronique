import 'package:equatable/equatable.dart';

import 'transaction.dart';

/// Bénéficiaire déduit de l'historique des transferts envoyés.
class RecentBeneficiary extends Equatable {
  const RecentBeneficiary({required this.name, required this.identifier});

  final String name;
  final String identifier;

  /// Nom à afficher (identifiant en repli).
  String get displayName => name.isEmpty ? identifier : name;

  /// Déduit les bénéficiaires distincts, du plus récent au plus ancien.
  /// Seuls les transferts sortants avec un identifiant sont retenus.
  static List<RecentBeneficiary> fromTransactions(
    List<Transaction> items, {
    int limit = 5,
  }) {
    final sorted = List<Transaction>.of(items)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final seen = <String>{};
    final result = <RecentBeneficiary>[];
    for (final t in sorted) {
      if (t.type != TransactionType.transfer || t.incoming) continue;
      final b = t.beneficiary;
      final identifier = b?.identifier ?? '';
      if (identifier.isEmpty || !seen.add(identifier)) continue;
      final name = (b?.name.isNotEmpty ?? false) ? b!.name : t.counterpartName;
      result.add(RecentBeneficiary(name: name, identifier: identifier));
      if (result.length >= limit) break;
    }
    return result;
  }

  @override
  List<Object?> get props => <Object?>[name, identifier];
}
