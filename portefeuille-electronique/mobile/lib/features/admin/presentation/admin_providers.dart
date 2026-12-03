import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/admin_repository.dart';
import '../domain/admin_models.dart';

/// Indicateurs du tableau de bord.
final adminStatsProvider = FutureProvider.autoDispose<AdminStats>((ref) {
  return ref.watch(adminRepositoryProvider).stats();
});

/// Paramètres système.
final adminSettingsProvider =
    FutureProvider.autoDispose<List<AdminSetting>>((ref) {
  return ref.watch(adminRepositoryProvider).settings();
});
