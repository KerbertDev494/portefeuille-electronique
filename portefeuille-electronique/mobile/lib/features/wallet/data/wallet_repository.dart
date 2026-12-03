import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/json_helpers.dart';
import '../domain/wallet.dart';

class WalletRepository {
  WalletRepository(this._api);

  final ApiClient _api;

  Future<Wallet> fetch() async {
    final data = await _api.get('wallet');
    return Wallet.fromJson(asJsonMap(data));
  }
}

final walletRepositoryProvider = Provider<WalletRepository>((ref) {
  return WalletRepository(ref.watch(apiClientProvider));
});

final walletProvider = FutureProvider.autoDispose<Wallet>((ref) {
  return ref.watch(walletRepositoryProvider).fetch();
});
