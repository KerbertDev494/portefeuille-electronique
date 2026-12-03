import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/paginated.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../data/admin_repository.dart';
import '../domain/admin_models.dart';
import 'admin_widgets.dart';

/// Journal d'audit : liste paginée, recherche et filtre par action.
class AdminAuditPage extends ConsumerStatefulWidget {
  const AdminAuditPage({super.key});

  @override
  ConsumerState<AdminAuditPage> createState() => _AdminAuditPageState();
}

class _AdminAuditPageState extends ConsumerState<AdminAuditPage> {
  static const List<(String, String)> _actions = <(String, String)>[
    ('Toutes', ''),
    ('Connexions', 'login_success'),
    ('Échecs de connexion', 'login_failed'),
    ('Transferts', 'transfer'),
    ('Retraits', 'withdrawal'),
    ('Retraits approuvés', 'withdrawal_approved'),
    ('Retraits rejetés', 'withdrawal_rejected'),
    ('Comptes bloqués', 'account_blocked'),
    ('Comptes débloqués', 'account_unblocked'),
    ('Paramètres', 'setting_changed'),
  ];

  String _action = '';
  String _query = '';

  Future<Paginated<AuditLogEntry>> _fetch(int page) {
    return ref.read(adminRepositoryProvider).auditLogs(
          action: _action.isEmpty ? null : _action,
          q: _query.isEmpty ? null : _query,
          page: page,
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Journal d\'audit')),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            AdminSearchField(
              hint: 'Acteur, objet ou action',
              initialValue: _query,
              onSubmitted: (v) => setState(() => _query = v),
            ),
            FilterChipsRow<String>(
              options: _actions,
              selected: _action,
              onSelected: (v) => setState(() => _action = v),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: AdminPagedList<AuditLogEntry>(
                resetKey: '$_action|$_query',
                fetch: _fetch,
                emptyIcon: Icons.history_edu_outlined,
                emptyTitle: 'Aucune entrée',
                emptyMessage: 'Aucune action ne correspond à ces filtres.',
                itemBuilder: (context, entry) => _AuditTile(entry: entry),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuditTile extends StatelessWidget {
  const _AuditTile({required this.entry});

  final AuditLogEntry entry;

  @override
  Widget build(BuildContext context) {
    final date =
        entry.createdAt == null ? '' : Formatters.dateTime(entry.createdAt!);
    final object = entry.objectType.isEmpty
        ? ''
        : '${entry.objectType} ${entry.objectId}'.trim();
    final details = entry.detailsText;
    return Semantics(
      container: true,
      label: '${auditActionLabel(entry.action)}, par ${entry.actor}, $date',
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(Icons.history_edu_outlined,
                    size: 20, color: AppColors.emerald),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    auditActionLabel(entry.action),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Par : ${entry.actor.isEmpty ? 'système' : entry.actor}',
              style: const TextStyle(fontSize: 13),
            ),
            if (object.isNotEmpty)
              Text(
                'Objet : $object',
                style: const TextStyle(fontSize: 13, color: AppColors.mist),
              ),
            if (details.isNotEmpty)
              Text(
                details,
                style: const TextStyle(fontSize: 12, color: AppColors.mist),
              ),
            if (date.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  date,
                  style: const TextStyle(fontSize: 12, color: AppColors.mist),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
