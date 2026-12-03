import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_chip.dart';
import '../../auth/presentation/auth_controller.dart';

/// « Recevoir » : QR code de l'identifiant, copier / partager.
class ReceivePage extends ConsumerWidget {
  const ReceivePage({super.key});

  Future<void> _copy(BuildContext context, String identifier) async {
    await Clipboard.setData(ClipboardData(text: identifier));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Identifiant copié.')),
    );
  }

  Future<void> _share(String identifier) async {
    await Share.share(
      'Envoyez-moi de l\'argent sur ${AppConfig.appName}. '
      'Mon identifiant : $identifier',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;

    return Scaffold(
      appBar: AppBar(title: const Text('Recevoir de l\'argent')),
      body: SafeArea(
        child: user == null
            ? const LoadingView()
            : ListView(
                padding: const EdgeInsets.all(20),
                children: <Widget>[
                  AppCard(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: <Widget>[
                        Semantics(
                          image: true,
                          label:
                              'QR code de votre identifiant ${user.identifier}',
                          child: ExcludeSemantics(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.line),
                              ),
                              child: QrImageView(
                                data: user.identifier,
                                version: QrVersions.auto,
                                size: 220,
                                backgroundColor: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          user.fullName,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        SelectableText(
                          user.identifier,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.emerald,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const InlineBanner(
                    kind: StatusKind.info,
                    message:
                        'Partagez cet identifiant ou ce QR code : l\'expéditeur '
                        'saisit votre identifiant dans « Envoyer ».',
                  ),
                  const SizedBox(height: 20),
                  AppButton(
                    label: 'Copier l\'identifiant',
                    icon: Icons.copy_outlined,
                    onPressed: () => _copy(context, user.identifier),
                  ),
                  const SizedBox(height: 12),
                  AppButton(
                    label: 'Partager',
                    icon: Icons.share_outlined,
                    variant: AppButtonVariant.secondary,
                    onPressed: () => _share(user.identifier),
                  ),
                ],
              ),
      ),
    );
  }
}
