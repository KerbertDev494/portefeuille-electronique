import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';

/// Coordonnées du support (à remplacer par les vraies avant publication).
class SupportInfo {
  SupportInfo._();

  static const String email = 'support@portefeuille-electronique.example';
  static const String phone = '+237 600 00 00 00';
  static const String hours = 'Du lundi au samedi, de 8 h à 18 h';
}

class _Faq {
  const _Faq(this.question, this.answer);

  final String question;
  final String answer;
}

const List<_Faq> _faqs = <_Faq>[
  _Faq(
    'Comment recharger mon portefeuille ?',
    'Depuis l\'accueil, touchez « Recharger », choisissez Orange Money, MTN '
        'Mobile Money ou carte, saisissez le montant puis confirmez avec votre '
        'code PIN. Les frais éventuels sont affichés avant la confirmation.',
  ),
  _Faq(
    'Comment envoyer de l\'argent ?',
    'Touchez « Envoyer », saisissez le téléphone ou l\'e-mail du bénéficiaire '
        '(il doit avoir un compte) et le montant, puis validez avec votre PIN.',
  ),
  _Faq(
    'Pourquoi mon retrait est-il « En attente » ?',
    'Un retrait doit être validé par l\'administration. Tant qu\'il est en '
        'attente, vous pouvez suivre son statut dans l\'historique. S\'il est '
        'rejeté, le montant et les frais vous sont remboursés.',
  ),
  _Faq(
    'J\'ai oublié ou bloqué mon code PIN, que faire ?',
    'Après plusieurs essais incorrects, le compte est verrouillé quelques '
        'minutes. Patientez puis réessayez. Vous pouvez changer votre PIN dans '
        'Profil > Sécurité.',
  ),
  _Faq(
    'Où trouver mon reçu ?',
    'Ouvrez une opération dans l\'historique pour afficher son reçu numérique '
        'et le partager.',
  ),
];

const String _termsText =
    'En utilisant l\'application, vous acceptez de l\'utiliser dans le respect '
    'de la loi et de ne pas partager votre mot de passe ni votre code PIN. '
    'Les opérations confirmées par PIN sont réputées effectuées par vous. '
    'Les plafonds et frais en vigueur sont affichés dans votre profil et avant '
    'chaque confirmation. Contactez le support en cas d\'opération suspecte.';

/// FAQ statique en accordéons.
class FaqSection extends StatelessWidget {
  const FaqSection({super.key});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: Column(
          children: <Widget>[
            for (final f in _faqs)
              ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                title: Text(
                  f.question,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                children: <Widget>[
                  Text(
                    f.answer,
                    style: const TextStyle(color: AppColors.mist, height: 1.4),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// Contact du support : toucher une ligne copie la valeur.
class SupportContactCard extends StatelessWidget {
  const SupportContactCard({super.key});

  Future<void> _copy(BuildContext context, String label, String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$label copié.')));
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: <Widget>[
          _ContactRow(
            icon: Icons.mail_outline,
            label: 'E-mail',
            value: SupportInfo.email,
            onTap: () => _copy(context, 'E-mail', SupportInfo.email),
          ),
          _ContactRow(
            icon: Icons.phone_outlined,
            label: 'Téléphone',
            value: SupportInfo.phone,
            onTap: () => _copy(context, 'Numéro', SupportInfo.phone),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(
              children: <Widget>[
                Icon(Icons.schedule, size: 18, color: AppColors.mist),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    SupportInfo.hours,
                    style: TextStyle(color: AppColors.mist, fontSize: 13),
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

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$label : $value. Toucher pour copier.',
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: <Widget>[
                Icon(icon, color: AppColors.emerald),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        label,
                        style: const TextStyle(
                          color: AppColors.mist,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        value,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.copy_outlined, size: 18, color: AppColors.mist),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Fenêtre « À propos / conditions d'utilisation ».
Future<void> showAboutSheet(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('À propos'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              AppConfig.appName,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const Text(
              'Version ${AppConfig.appVersion}',
              style: TextStyle(color: AppColors.mist),
            ),
            const SizedBox(height: 16),
            const Text(
              'Conditions d\'utilisation',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            const Text(_termsText, style: TextStyle(height: 1.4)),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Fermer'),
        ),
      ],
    ),
  );
}
