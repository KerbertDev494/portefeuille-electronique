import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/page_back_button.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_chip.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/profile_repository.dart';
import 'help_section.dart';
import '../domain/limits.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  Future<void> _editName(BuildContext context, WidgetRef ref) async {
    final user = ref.read(authControllerProvider).user;
    if (user == null) return;
    final newName = await showDialog<String>(
      context: context,
      builder: (_) => _EditNameDialog(initial: user.fullName),
    );
    if (newName == null || newName == user.fullName) return;
    try {
      final updated =
          await ref.read(profileRepositoryProvider).updateName(newName);
      ref.read(authControllerProvider.notifier).updateUser(updated);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Nom mis à jour.')));
    } on ApiException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Se déconnecter ?'),
        content: const Text('Vous devrez saisir à nouveau votre mot de passe et votre PIN.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Se déconnecter'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(authControllerProvider.notifier).logout();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final limits = ref.watch(limitsProvider);

    return Scaffold(
      appBar: AppBar(
        leading: const PageBackButton(fallbackLocation: '/home'),
        title: const Text('Profil'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            if (user != null)
              AppCard(
                child: Row(
                  children: <Widget>[
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: AppColors.mint,
                      child: Text(
                        Formatters.initials(user.fullName),
                        style: const TextStyle(
                          color: AppColors.emerald,
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            user.fullName,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                          ),
                          Text(
                            user.identifier,
                            style: const TextStyle(color: AppColors.mist),
                          ),
                          const SizedBox(height: 6),
                          StatusChip(
                            kind: user.isActive ? StatusKind.success : StatusKind.pending,
                            label: user.isActive ? 'Compte actif' : 'Compte non actif',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 20),
            const _SectionTitle('Compte'),
            if (user != null && user.createdAt != null) ...<Widget>[
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  'Membre depuis le ${Formatters.date(user.createdAt!)}',
                  style: const TextStyle(color: AppColors.mist),
                ),
              ),
            ],
            _SettingsTile(
              icon: Icons.edit_outlined,
              title: 'Modifier mon nom',
              onTap: () => _editName(context, ref),
            ),
            if (user != null && user.role == 'admin') ...<Widget>[
              const SizedBox(height: 10),
              _SettingsTile(
                icon: Icons.admin_panel_settings_outlined,
                title: 'Espace administration',
                onTap: () => context.go('/admin'),
              ),
            ],
            const SizedBox(height: 20),
            const _SectionTitle('Sécurité'),
            _SettingsTile(
              icon: Icons.lock_outline,
              title: 'Changer mon mot de passe',
              onTap: () => context.push('/change-password'),
            ),
            const SizedBox(height: 10),
            _SettingsTile(
              icon: Icons.pin_outlined,
              title: 'Changer mon code PIN',
              onTap: () => context.push('/change-pin'),
            ),
            const SizedBox(height: 20),
            const _SectionTitle('Limites'),
            limits.when(
              loading: () => const SizedBox(height: 80, child: LoadingView()),
              error: (e, _) => AppCard(
                child: ErrorView.from(
                  e,
                  onRetry: () => ref.invalidate(limitsProvider),
                ),
              ),
              data: (l) => _LimitsCard(limits: l),
            ),
            const SizedBox(height: 20),
            const _SectionTitle('Aide & support'),
            const FaqSection(),
            const SizedBox(height: 10),
            const SupportContactCard(),
            const SizedBox(height: 20),
            const _SectionTitle('À propos'),
            _SettingsTile(
              icon: Icons.info_outline,
              title: 'À propos et conditions d\'utilisation',
              onTap: () => showAboutSheet(context),
            ),
            const SizedBox(height: 24),
            AppButton(
              label: 'Se déconnecter',
              icon: Icons.logout,
              variant: AppButtonVariant.danger,
              onPressed: () => _logout(context, ref),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: title,
      excludeSemantics: true,
      onTap: onTap,
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 28),
          child: Row(
            children: <Widget>[
              Icon(icon, color: AppColors.emerald),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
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

class _LimitsCard extends StatelessWidget {
  const _LimitsCard({required this.limits});

  final Limits limits;

  String _fee(double? v) => v == null ? 'Selon barème' : Formatters.fcfa(v);

  @override
  Widget build(BuildContext context) {
    final rows = <(String, String)>[
      ('Plafond par opération', Formatters.fcfa(limits.perTransaction)),
      ('Plafond par jour', Formatters.fcfa(limits.perDay)),
      ('Utilisé aujourd\'hui', Formatters.fcfa(limits.usedToday)),
      ('Solde maximum', Formatters.fcfa(limits.maxBalance)),
      ('Tarif transfert / 1 000 FCFA', _fee(limits.feeTransfer)),
      ('Tarif retrait / 1 000 FCFA', _fee(limits.feeWithdrawal)),
      ('Frais de recharge', _fee(limits.feeRecharge)),
    ];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Text(
            'Plafonds et frais',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 8),
          const Text(
            'Une remise de 2 % est appliquée aux tarifs de transfert et de '
            'retrait. Les frais sont arrondis au FCFA le plus proche '
            '(minimum 1 FCFA).',
            style: TextStyle(color: AppColors.mist, fontSize: 13, height: 1.4),
          ),
          const SizedBox(height: 8),
          for (final r in rows)
            Semantics(
              container: true,
              label: '${r.$1} : ${r.$2}',
              excludeSemantics: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Flexible(
                      child: Text(r.$1, style: const TextStyle(color: AppColors.mist)),
                    ),
                    const SizedBox(width: 12),
                    Text(r.$2, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EditNameDialog extends StatefulWidget {
  const _EditNameDialog({required this.initial});

  final String initial;

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller =
      TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Modifier mon nom'),
      content: Form(
        key: _formKey,
        child: AppTextField(
          controller: _controller,
          label: 'Nom complet',
          autofocus: true,
          textInputAction: TextInputAction.done,
          validator: Validators.fullName,
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        TextButton(
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.of(context).pop(_controller.text.trim());
            }
          },
          child: const Text('Enregistrer'),
        ),
      ],
    );
  }
}
