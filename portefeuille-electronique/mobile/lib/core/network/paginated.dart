import 'json_helpers.dart';

/// Réponse paginée DRF : {count, next, previous, results}.
class Paginated<T> {
  const Paginated({
    required this.count,
    required this.results,
    this.next,
    this.previous,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<T> results;

  bool get hasNext => next != null && next!.isNotEmpty;

  /// Accepte aussi une simple liste (réponse non paginée).
  factory Paginated.fromJson(
    Object? json,
    T Function(Map<String, dynamic> item) parse,
  ) {
    if (json is List) {
      final items = json.map((e) => parse(asJsonMap(e))).toList();
      return Paginated<T>(count: items.length, results: items);
    }
    final map = asJsonMap(json);
    final items =
        asJsonList(map['results']).map((e) => parse(asJsonMap(e))).toList();
    final count = map['count'];
    return Paginated<T>(
      count: count is num ? count.toInt() : items.length,
      next: map['next'] as String?,
      previous: map['previous'] as String?,
      results: items,
    );
  }
}
