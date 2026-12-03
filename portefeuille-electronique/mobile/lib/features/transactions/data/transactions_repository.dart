import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/json_helpers.dart';
import '../../../core/network/paginated.dart';
import '../domain/quote.dart';
import '../domain/transaction.dart';
import '../domain/transaction_draft.dart';

class TransactionsRepository {
  TransactionsRepository(this._api);

  final ApiClient _api;

  Future<Quote> quote({required String type, required int amount}) async {
    final data = await _api.get('transactions/quote', query: <String, dynamic>{
      'type': type,
      'amount': amount,
    });
    return Quote.fromJson(asJsonMap(data));
  }

  /// Envoie l'opération confirmée. `idempotencyKey` : un UUID par tentative.
  Future<Transaction> submit(
    TransactionDraft draft, {
    required String pin,
    required String idempotencyKey,
  }) async {
    final headers = <String, String>{'Idempotency-Key': idempotencyKey};
    final String path;
    final Map<String, dynamic> body;

    if (draft.kind == TransactionType.recharge) {
      path = 'transactions/recharge';
      body = <String, dynamic>{
        'amount': draft.amount,
        'method': draft.method,
        'pin': pin,
      };
    } else if (draft.kind == TransactionType.transfer) {
      path = 'transactions/transfer';
      body = <String, dynamic>{
        'recipient': draft.recipient,
        'amount': draft.amount,
        'pin': pin,
      };
    } else if (draft.kind == TransactionType.withdrawal) {
      path = 'transactions/withdraw';
      body = <String, dynamic>{
        'amount': draft.amount,
        'method': draft.method,
        'phone': draft.phone,
        'pin': pin,
      };
    } else {
      throw ArgumentError('Type d\'opération non supporté : ${draft.kind}');
    }

    final data = await _api.post(path, data: body, headers: headers);
    return Transaction.fromJson(asJsonMap(data));
  }

  Future<Paginated<Transaction>> list({
    String? type,
    String? status,
    String? dateFrom,
    String? dateTo,
    int page = 1,
  }) async {
    final data = await _api.get('transactions', query: <String, dynamic>{
      'type': type,
      'status': status,
      'date_from': dateFrom,
      'date_to': dateTo,
      'page': page,
    });
    return Paginated<Transaction>.fromJson(data, Transaction.fromJson);
  }

  Future<Transaction> receipt(String id) async {
    final data = await _api.get('transactions/$id/receipt');
    return Transaction.fromJson(asJsonMap(data));
  }
}

final transactionsRepositoryProvider = Provider<TransactionsRepository>((ref) {
  return TransactionsRepository(ref.watch(apiClientProvider));
});
