import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../notifications/presentation/notifications_controller.dart';
import '../../wallet/data/wallet_repository.dart';
import '../data/transactions_repository.dart';
import '../domain/month_summary.dart';
import '../domain/quote.dart';
import '../domain/recent_beneficiary.dart';
import '../domain/transaction.dart';
import '../domain/transaction_draft.dart';

/// Frais d'une opération avant confirmation.
final quoteProvider =
    FutureProvider.autoDispose.family<Quote, QuoteArgs>((ref, args) {
  return ref
      .watch(transactionsRepositoryProvider)
      .quote(type: args.type, amount: args.amount);
});

/// 3 dernières opérations (accueil).
final recentTransactionsProvider =
    FutureProvider.autoDispose<List<Transaction>>((ref) async {
  final page = await ref.watch(transactionsRepositoryProvider).list();
  return page.results.take(3).toList();
});

/// Opérations du mois en cours (jusqu'à 5 pages) pour le bloc « Ce mois-ci ».
final monthTransactionsProvider =
    FutureProvider.autoDispose<MonthSummary>((ref) async {
  final repo = ref.watch(transactionsRepositoryProvider);
  final now = DateTime.now();
  final from = Formatters.apiDate(DateTime(now.year, now.month, 1));
  final to = Formatters.apiDate(now);
  final all = <Transaction>[];
  var page = 1;
  while (page <= 5) {
    final result = await repo.list(dateFrom: from, dateTo: to, page: page);
    all.addAll(result.results);
    if (!result.hasNext) break;
    page++;
  }
  return MonthSummary.compute(all, now);
});

/// Bénéficiaires récents déduits des transferts envoyés.
final recentBeneficiariesProvider =
    FutureProvider.autoDispose<List<RecentBeneficiary>>((ref) async {
  final page = await ref
      .watch(transactionsRepositoryProvider)
      .list(type: TransactionType.transfer.apiValue);
  return RecentBeneficiary.fromTransactions(page.results);
});

/// Reçu d'une opération.
final receiptProvider =
    FutureProvider.autoDispose.family<Transaction, String>((ref, id) {
  return ref.watch(transactionsRepositoryProvider).receipt(id);
});

/// Rafraîchit les données dépendant du solde après une opération.
void refreshAfterOperation(WidgetRef ref) {
  ref.invalidate(walletProvider);
  ref.invalidate(recentTransactionsProvider);
  ref.invalidate(monthTransactionsProvider);
  ref.invalidate(recentBeneficiariesProvider);
  ref.invalidate(historyControllerProvider);
  ref.invalidate(notificationsControllerProvider);
  ref.invalidate(unreadCountProvider);
}

// --- Historique filtrable ---

enum HistoryPeriod { all, week, month, custom }

class HistoryFilter extends Equatable {
  const HistoryFilter({
    this.type,
    this.status,
    this.period = HistoryPeriod.all,
    this.customFrom,
    this.customTo,
  });

  final TransactionType? type;
  final TransactionStatus? status;
  final HistoryPeriod period;
  final DateTime? customFrom;
  final DateTime? customTo;

  HistoryFilter copyWith({
    TransactionType? type,
    bool clearType = false,
    TransactionStatus? status,
    bool clearStatus = false,
    HistoryPeriod? period,
    DateTime? customFrom,
    DateTime? customTo,
  }) {
    return HistoryFilter(
      type: clearType ? null : (type ?? this.type),
      status: clearStatus ? null : (status ?? this.status),
      period: period ?? this.period,
      customFrom: customFrom ?? this.customFrom,
      customTo: customTo ?? this.customTo,
    );
  }

  String? get dateFrom {
    switch (period) {
      case HistoryPeriod.all:
        return null;
      case HistoryPeriod.week:
        return Formatters.apiDate(
            DateTime.now().subtract(const Duration(days: 6)));
      case HistoryPeriod.month:
        return Formatters.apiDate(
            DateTime.now().subtract(const Duration(days: 29)));
      case HistoryPeriod.custom:
        return customFrom == null ? null : Formatters.apiDate(customFrom!);
    }
  }

  String? get dateTo {
    switch (period) {
      case HistoryPeriod.all:
        return null;
      case HistoryPeriod.week:
      case HistoryPeriod.month:
        return Formatters.apiDate(DateTime.now());
      case HistoryPeriod.custom:
        return customTo == null ? null : Formatters.apiDate(customTo!);
    }
  }

  @override
  List<Object?> get props => <Object?>[type, status, period, customFrom, customTo];
}

final historyFilterProvider =
    StateProvider<HistoryFilter>((ref) => const HistoryFilter());

/// Recherche locale (sur les opérations déjà chargées).
final historySearchProvider = StateProvider<String>((ref) => '');

class HistoryState {
  const HistoryState({
    required this.items,
    required this.page,
    required this.hasMore,
    this.loadingMore = false,
    this.loadMoreError,
  });

  final List<Transaction> items;
  final int page;
  final bool hasMore;
  final bool loadingMore;
  final String? loadMoreError;

  HistoryState copyWith({
    List<Transaction>? items,
    int? page,
    bool? hasMore,
    bool? loadingMore,
    String? loadMoreError,
  }) {
    return HistoryState(
      items: items ?? this.items,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
      loadMoreError: loadMoreError,
    );
  }
}

class HistoryController extends AutoDisposeAsyncNotifier<HistoryState> {
  @override
  Future<HistoryState> build() async {
    final filter = ref.watch(historyFilterProvider);
    final page = await _fetch(filter, 1);
    return HistoryState(items: page.results, page: 1, hasMore: page.hasNext);
  }

  Future<_Page> _fetch(HistoryFilter f, int page) async {
    final result = await ref.read(transactionsRepositoryProvider).list(
          type: f.type?.apiValue,
          status: f.status?.name,
          dateFrom: f.dateFrom,
          dateTo: f.dateTo,
          page: page,
        );
    return _Page(result.results, result.hasNext);
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || !current.hasMore || current.loadingMore) return;
    state = AsyncData(current.copyWith(loadingMore: true));
    try {
      final next = await _fetch(ref.read(historyFilterProvider), current.page + 1);
      state = AsyncData(current.copyWith(
        items: <Transaction>[...current.items, ...next.results],
        page: current.page + 1,
        hasMore: next.hasNext,
        loadingMore: false,
      ));
    } on ApiException catch (e) {
      state = AsyncData(
        current.copyWith(loadingMore: false, loadMoreError: e.message),
      );
    }
  }
}

class _Page {
  const _Page(this.results, this.hasNext);

  final List<Transaction> results;
  final bool hasNext;
}

final historyControllerProvider =
    AsyncNotifierProvider.autoDispose<HistoryController, HistoryState>(
        HistoryController.new);
