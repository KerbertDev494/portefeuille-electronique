import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/page_back_button.dart';
import '../../../core/widgets/state_views.dart';
import '../domain/admin_models.dart';
import 'admin_providers.dart';

/// Tableau de bord administrateur : 4 indicateurs + accès aux sections.
class AdminDashboardPage extends ConsumerWidget {
  const AdminDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(adminStatsProvider);

    return Scaffold(
      appBar: AppBar(
        leading: const PageBackButton(fallbackLocation: '/home'),
        title: const Text('Administration'),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(adminStatsProvider);
            try {
              await ref.read(adminStatsProvider.future);
            } catch (_) {}
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              stats.when(
                loading: () => const SizedBox(height: 220, child: LoadingView()),
                error: (e, _) => SizedBox(
                  height: 260,
                  child: ErrorView.from(
                    e,
                    onRetry: () => ref.invalidate(adminStatsProvider),
                  ),
                ),
                data: (s) => _StatsGrid(stats: s),
              ),
              const SizedBox(height: 24),
              Semantics(
                header: true,
                child: const Text(
                  'Gestion',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 10),
              _NavTile(
                icon: Icons.people_outline,
                title: 'Utilisateurs',
                subtitle: 'Rechercher, bloquer ou débloquer un compte',
                onTap: () => context.push('/admin/users'),
              ),
              const SizedBox(height: 10),
              _NavTile(
                icon: Icons.swap_horiz,
                title: 'Opérations',
                subtitle: 'Approuver ou rejeter les retraits en attente',
                onTap: () => context.push('/admin/transactions'),
              ),
              const SizedBox(height: 10),
              _NavTile(
                icon: Icons.tune,
                title: 'Paramètres',
                subtitle: 'Plafonds, frais et règles de sécurité',
                onTap: () => context.push('/admin/settings'),
              ),
              const SizedBox(height: 10),
              _NavTile(
                icon: Icons.history_edu_outlined,
                title: 'Journal d\'audit',
                subtitle: 'Historique des actions sensibles',
                onTap: () => context.push('/admin/audit'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.stats});

  final AdminStats stats;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        IntrinsicHeight(
          child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: _StatCard(
                icon: Icons.bolt_outlined,
                label: 'Opérations aujourd\'hui',
                value: Formatters.groupDigits(stats.operationsToday),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                icon: Icons.account_balance_wallet_outlined,
                label: 'Volume du jour',
                value: Formatters.fcfa(stats.volumeToday),
              ),
            ),
          ],
        ),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: _StatCard(
                icon: Icons.verified_user_outlined,
                label: 'Comptes actifs',
                value: Formatters.groupDigits(stats.activeAccounts),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                icon: Icons.schedule,
                label: 'Opérations en attente',
                value: Formatters.groupDigits(stats.pendingOperations),
                highlight: stats.pendingOperations > 0,
                note: stats.pendingOperations > 0 ? 'À traiter' : null,
                onTap: () => context.push('/admin/transactions'),
              ),
            ),
          ],
        ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    this.highlight = false,
    this.note,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool highlight;
  final String? note;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: onTap != null,
      label: '$label : $value${note == null ? '' : '. $note'}',
      excludeSemantics: true,
      onTap: onTap,
      child: AppCard(
        onTap: onTap,
        color: highlight ? AppColors.pendingBg : Colors.white,
        borderColor: highlight ? AppColors.pendingFg : AppColors.line,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(
              icon,
              color: highlight ? AppColors.pendingFg : AppColors.emerald,
            ),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(color: AppColors.mist, fontSize: 13),
            ),
            if (note != null) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                note!,
                style: const TextStyle(
                  color: AppColors.pendingFg,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$title. $subtitle',
      excludeSemantics: true,
      onTap: onTap,
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: <Widget>[
              Icon(icon, color: AppColors.emerald),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.mist,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.mist),
            ],
          ),
        ),
      ),
    );
  }
}
