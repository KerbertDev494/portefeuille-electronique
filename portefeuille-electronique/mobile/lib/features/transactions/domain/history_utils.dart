import 'package:intl/intl.dart';

import 'transaction.dart';

/// Opérations d'un même jour (heure locale).
class DayGroup {
  const DayGroup({required this.day, required this.items});

  /// Minuit local du jour.
  final DateTime day;
  final List<Transaction> items;
}

/// Regroupe par jour local, jours récents d'abord, ordre d'entrée conservé
/// à l'intérieur d'un jour.
List<DayGroup> groupByDay(List<Transaction> items) {
  final map = <DateTime, List<Transaction>>{};
  for (final t in items) {
    final d = t.createdAt.toLocal();
    final day = DateTime(d.year, d.month, d.day);
    map.putIfAbsent(day, () => <Transaction>[]).add(t);
  }
  final days = map.keys.toList()..sort((a, b) => b.compareTo(a));
  return <DayGroup>[
    for (final day in days) DayGroup(day: day, items: map[day]!),
  ];
}

/// Filtre local : titre, référence, contrepartie, réseau, identifiants.
List<Transaction> filterTransactions(List<Transaction> items, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return items;
  bool match(String? value) => (value ?? '').toLowerCase().contains(q);
  return items.where((t) {
    return match(t.title) ||
        match(t.reference) ||
        match(t.counterpartName) ||
        match(t.network) ||
        match(t.sender?.name) ||
        match(t.sender?.identifier) ||
        match(t.beneficiary?.name) ||
        match(t.beneficiary?.identifier);
  }).toList();
}

/// "Aujourd'hui", "Hier" ou "samedi 28 novembre" (nécessite fr_FR initialisé).
String dayLabel(DateTime day, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  final diff = today.difference(DateTime(day.year, day.month, day.day)).inDays;
  if (diff == 0) return 'Aujourd\'hui';
  if (diff == 1) return 'Hier';
  return DateFormat('EEEE d MMMM', 'fr_FR').format(day);
}
