import 'package:flutter/material.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/paginated.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/state_views.dart';

/// Boîte de confirmation. Renvoie true si l'utilisateur confirme.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(child: Text(message)),
      actions: <Widget>[
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Annuler'),
        ),
        TextButton(
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            foregroundColor:
                destructive ? AppColors.failedFg : AppColors.emerald,
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

void showAdminSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

/// Message d'erreur affichable pour une erreur quelconque.
String adminErrorMessage(Object error) {
  return error is ApiException
      ? error.message
      : 'Une erreur inattendue est survenue.';
}

/// Rangée de pastilles de filtre (une seule valeur sélectionnée).
class FilterChipsRow<T> extends StatelessWidget {
  const FilterChipsRow({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<(String, T)> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: <Widget>[
          for (final o in options)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(o.$1),
                selected: selected == o.$2,
                onSelected: (_) => onSelected(o.$2),
              ),
            ),
        ],
      ),
    );
  }
}

/// Champ de recherche (valide à la saisie sur « Rechercher » du clavier).
class AdminSearchField extends StatefulWidget {
  const AdminSearchField({
    super.key,
    required this.hint,
    required this.onSubmitted,
    this.initialValue = '',
  });

  final String hint;
  final String initialValue;
  final ValueChanged<String> onSubmitted;

  @override
  State<AdminSearchField> createState() => _AdminSearchFieldState();
}

class _AdminSearchFieldState extends State<AdminSearchField> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: TextField(
        controller: _controller,
        textInputAction: TextInputAction.search,
        onSubmitted: (v) => widget.onSubmitted(v.trim()),
        decoration: InputDecoration(
          hintText: widget.hint,
          filled: true,
          fillColor: Colors.white,
          prefixIcon: const Icon(Icons.search, color: AppColors.mist),
          suffixIcon: IconButton(
            tooltip: 'Effacer la recherche',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: const Icon(Icons.close, color: AppColors.mist),
            onPressed: () {
              _controller.clear();
              widget.onSubmitted('');
            },
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
            borderSide: const BorderSide(color: AppColors.emerald, width: 2),
          ),
        ),
      ),
    );
  }
}

typedef PageFetcher<T> = Future<Paginated<T>> Function(int page);

/// Liste paginée (chargement / vide / erreur / « Voir plus »).
///
/// Pour changer de filtre, le parent change `resetKey` : la première page
/// est alors rechargée.
class AdminPagedList<T> extends StatefulWidget {
  const AdminPagedList({
    super.key,
    required this.fetch,
    required this.itemBuilder,
    required this.emptyTitle,
    this.resetKey,
    this.emptyMessage,
    this.emptyIcon = Icons.inbox_outlined,
  });

  /// Quand cette valeur change (nouveau filtre), la liste est rechargée.
  final Object? resetKey;

  final PageFetcher<T> fetch;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final String emptyTitle;
  final String? emptyMessage;
  final IconData emptyIcon;

  @override
  State<AdminPagedList<T>> createState() => AdminPagedListState<T>();
}

class AdminPagedListState<T> extends State<AdminPagedList<T>> {
  final List<T> _items = <T>[];
  int _page = 1;
  bool _hasMore = false;
  bool _loading = true;
  bool _loadingMore = false;
  Object? _error;
  String? _moreError;

  @override
  void initState() {
    super.initState();
    _fetchFirst();
  }

  @override
  void didUpdateWidget(covariant AdminPagedList<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.resetKey != widget.resetKey) {
      _loadFirst();
    }
  }

  Future<void> _loadFirst() {
    setState(() {
      _loading = true;
      _error = null;
    });
    return _fetchFirst();
  }

  Future<void> _fetchFirst() async {
    try {
      final result = await widget.fetch(1);
      if (!mounted) return;
      setState(() {
        _items
          ..clear()
          ..addAll(result.results);
        _page = 1;
        _hasMore = result.hasNext;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() {
      _loadingMore = true;
      _moreError = null;
    });
    try {
      final result = await widget.fetch(_page + 1);
      if (!mounted) return;
      setState(() {
        _items.addAll(result.results);
        _page += 1;
        _hasMore = result.hasNext;
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _moreError = adminErrorMessage(e);
        _loadingMore = false;
      });
    }
  }

  /// Recharge la première page.
  Future<void> reload() => _loadFirst();

  /// Remplace l'élément qui vérifie [match] (après une action).
  void replaceItem(bool Function(T item) match, T replacement) {
    final index = _items.indexWhere(match);
    if (index < 0) return;
    setState(() => _items[index] = replacement);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LoadingView();
    if (_error != null) {
      return ErrorView.from(_error!, onRetry: _loadFirst);
    }
    if (_items.isEmpty) {
      return EmptyView(
        icon: widget.emptyIcon,
        title: widget.emptyTitle,
        message: widget.emptyMessage,
      );
    }
    return RefreshIndicator(
      onRefresh: _fetchFirst,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        itemCount: _items.length + 1,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index == _items.length) return _footer();
          return widget.itemBuilder(context, _items[index]);
        },
      ),
    );
  }

  Widget _footer() {
    if (!_hasMore) return const SizedBox(height: 8);
    return Column(
      children: <Widget>[
        if (_moreError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InlineBanner(message: _moreError!),
          ),
        AppButton(
          label: 'Voir plus',
          variant: AppButtonVariant.secondary,
          loading: _loadingMore,
          onPressed: _loadMore,
        ),
      ],
    );
  }
}
