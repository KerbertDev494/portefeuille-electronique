import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/page_back_button.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_chip.dart';
import '../domain/history_utils.dart';
import '../domain/transaction.dart';
import 'transactions_providers.dart';
import 'widgets/transaction_tile.dart';

/// Marqueur : rappel que la recherche porte sur les opérations chargées.
class _SearchNotice {
  const _SearchNotice();
}

/// Historique : recherche locale, filtres (type, statut, période), jours.
class HistoryPage extends ConsumerWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(historyControllerProvider);
    final query = ref.watch(historySearchProvider);

    return Scaffold(
      appBar: AppBar(
        leading: const PageBackButton(fallbackLocation: '/home'),
        title: const Text('Historique'),
      ),
      body: Column(
        children: <Widget>[
          const _Header(),
          Expanded(
            child: async.when(
              loading: () => const LoadingView(),
              error: (e, _) => ErrorView.from(
                e,
                onRetry: () => ref.invalidate(historyControllerProvider),
              ),
              data: (state) {
                if (state.items.isEmpty) {
                  return const EmptyView(
                    icon: Icons.receipt_long_outlined,
                    title: 'Aucune opération',
                    message: 'Aucune opération ne correspond à ces filtres.',
                  );
                }
                final visible = filterTransactions(state.items, query);
                final searching = query.trim().isNotEmpty;
                if (visible.isEmpty && !state.hasMore) {
                  return const EmptyView(
                    icon: Icons.search_off,
                    title: 'Aucun résultat',
                    message: 'Aucune opération ne correspond à votre recherche.',
                  );
                }

                final rows = <Object>[];
                if (searching) rows.add(const _SearchNotice());
                for (final group in groupByDay(visible)) {
                  rows.add(dayLabel(group.day));
                  rows.addAll(group.items);
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(historyControllerProvider);
                    try {
                      await ref.read(historyControllerProvider.future);
                    } catch (_) {}
                  },
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    itemCount: rows.length + 1,
                    itemBuilder: (context, index) {
                      if (index == rows.length) {
                        return _Footer(state: state);
                      }
                      final row = rows[index];
                      if (row is String) return _DayHeader(label: row);
                      if (row is Transaction) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: TransactionTile(transaction: row),
                        );
                      }
                      return const Padding(
                        padding: EdgeInsets.only(bottom: 10),
                        child: InlineBanner(
                          kind: StatusKind.info,
                          message:
                              'La recherche porte sur les opérations déjà '
                              'chargées. Utilisez « Voir plus » pour en charger '
                              'davantage.',
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Semantics(
        header: true,
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: AppColors.mist,
          ),
        ),
      ),
    );
  }
}

class _Footer extends ConsumerWidget {
  const _Footer({required this.state});

  final HistoryState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!state.hasMore) return const SizedBox(height: 8);
    return Column(
      children: <Widget>[
        if (state.loadMoreError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InlineBanner(message: state.loadMoreError!),
          ),
        AppButton(
          label: 'Voir plus',
          variant: AppButtonVariant.secondary,
          loading: state.loadingMore,
          onPressed: () => ref.read(historyControllerProvider.notifier).loadMore(),
        ),
      ],
    );
  }
}

/// Barre de recherche + panneau de filtres repliable.
class _Header extends ConsumerStatefulWidget {
  const _Header();

  @override
  ConsumerState<_Header> createState() => _HeaderState();
}

class _HeaderState extends ConsumerState<_Header> {
  late final TextEditingController _search =
      TextEditingController(text: ref.read(historySearchProvider));
  bool _open = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(historyFilterProvider);
    final activeCount = (filter.type != null ? 1 : 0) +
        (filter.status != null ? 1 : 0) +
        (filter.period != HistoryPeriod.all ? 1 : 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
          child: Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onChanged: (v) {
                    ref.read(historySearchProvider.notifier).state = v;
                    setState(() {});
                  },
                  decoration: InputDecoration(
                    hintText: 'Rechercher une opération',
                    filled: true,
                    fillColor: Colors.white,
                    prefixIcon: const Icon(Icons.search, color: AppColors.mist),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Effacer la recherche',
                            constraints: const BoxConstraints(
                                minWidth: 48, minHeight: 48),
                            icon: const Icon(Icons.close, color: AppColors.mist),
                            onPressed: () {
                              _search.clear();
                              ref.read(historySearchProvider.notifier).state =
                                  '';
                              setState(() {});
                            },
                          ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColors.line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColors.line),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide:
                          const BorderSide(color: AppColors.emerald, width: 2),
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: _open ? 'Masquer les filtres' : 'Afficher les filtres',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: () => setState(() => _open = !_open),
                icon: Badge(
                  isLabelVisible: activeCount > 0,
                  label: Text('$activeCount'),
                  child: Icon(
                    _open ? Icons.filter_list_off : Icons.filter_list,
                    color: AppColors.emerald,
                  ),
                ),
              ),
            ],
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: _open ? const _Filters() : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

class _Filters extends ConsumerWidget {
  const _Filters();

  static const List<(String, TransactionType?)> _types =
      <(String, TransactionType?)>[
    ('Tout', null),
    ('Recharges', TransactionType.recharge),
    ('Transferts', TransactionType.transfer),
    ('Retraits', TransactionType.withdrawal),
  ];

  static const List<(String, TransactionStatus?)> _statuses =
      <(String, TransactionStatus?)>[
    ('Tous', null),
    ('En attente', TransactionStatus.pending),
    ('Validées', TransactionStatus.success),
    ('Échouées', TransactionStatus.failed),
  ];

  static const List<(String, HistoryPeriod)> _periods =
      <(String, HistoryPeriod)>[
    ('Toute période', HistoryPeriod.all),
    ('7 jours', HistoryPeriod.week),
    ('30 jours', HistoryPeriod.month),
    ('Personnalisée', HistoryPeriod.custom),
  ];

  Future<void> _pickRange(BuildContext context, WidgetRef ref) async {
    final filter = ref.read(historyFilterProvider);
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: now,
      initialDateRange: (filter.customFrom != null && filter.customTo != null)
          ? DateTimeRange(start: filter.customFrom!, end: filter.customTo!)
          : null,
      helpText: 'Choisir une période',
      saveText: 'Valider',
    );
    if (range == null) return;
    ref.read(historyFilterProvider.notifier).state = filter.copyWith(
      period: HistoryPeriod.custom,
      customFrom: range.start,
      customTo: range.end,
    );
  }

  Widget _label(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontWeight: FontWeight.w800,
        color: AppColors.mist,
        fontSize: 12,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(historyFilterProvider);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _label('Type'),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                for (final t in _types)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(t.$1),
                      selected: filter.type == t.$2,
                      onSelected: (_) {
                        ref.read(historyFilterProvider.notifier).state =
                            filter.copyWith(type: t.$2, clearType: t.$2 == null);
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          _label('Statut'),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                for (final s in _statuses)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(s.$1),
                      selected: filter.status == s.$2,
                      onSelected: (_) {
                        ref.read(historyFilterProvider.notifier).state =
                            filter.copyWith(
                          status: s.$2,
                          clearStatus: s.$2 == null,
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          _label('Période'),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                for (final p in _periods)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        p.$2 == HistoryPeriod.custom &&
                                filter.period == HistoryPeriod.custom &&
                                filter.customFrom != null &&
                                filter.customTo != null
                            ? '${Formatters.date(filter.customFrom!)} - ${Formatters.date(filter.customTo!)}'
                            : p.$1,
                      ),
                      selected: filter.period == p.$2,
                      onSelected: (_) {
                        if (p.$2 == HistoryPeriod.custom) {
                          _pickRange(context, ref);
                        } else {
                          ref.read(historyFilterProvider.notifier).state =
                              filter.copyWith(period: p.$2);
                        }
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
