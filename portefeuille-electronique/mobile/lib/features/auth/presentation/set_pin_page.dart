import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/auth_layout.dart';
import '../../../core/widgets/pin_pad.dart';
import '../../../core/widgets/state_views.dart';
import 'auth_args.dart';
import 'auth_controller.dart';

/// Création du PIN (saisie puis confirmation). Active le compte.
class SetPinPage extends ConsumerStatefulWidget {
  const SetPinPage({super.key, required this.args});

  final SetPinArgs args;

  @override
  ConsumerState<SetPinPage> createState() => _SetPinPageState();
}

class _SetPinPageState extends ConsumerState<SetPinPage> {
  String _pin = '';
  String? _firstPin; // non nul = étape de confirmation
  bool _loading = false;
  String? _error;

  bool get _confirming => _firstPin != null;

  void _onChanged(String value) {
    setState(() {
      _pin = value;
      _error = null;
    });
    if (value.length < AppConfig.pinLength) return;

    if (!_confirming) {
      setState(() {
        _firstPin = value;
        _pin = '';
      });
    } else if (value == _firstPin) {
      _submit(value);
    } else {
      setState(() {
        _firstPin = null;
        _pin = '';
        _error = 'Les deux codes ne correspondent pas. Recommencez.';
      });
    }
  }

  Future<void> _submit(String pin) async {
    setState(() => _loading = true);
    try {
      await ref.read(authControllerProvider.notifier).completePinSetup(
            pinToken: widget.args.pinToken,
            pin: pin,
          );
      // Le routeur redirige automatiquement vers l'accueil.
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _firstPin = null;
        _pin = '';
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      title: _confirming ? 'Confirmez votre PIN' : 'Créez votre PIN',
      subtitle: _confirming
          ? 'Saisissez à nouveau votre code PIN pour le confirmer.'
          : 'Choisissez un code PIN à ${AppConfig.pinLength} chiffres. '
              'Il vous sera demandé à chaque connexion et à chaque opération.',
      children: <Widget>[
        Center(
          child: PinPad(
            value: _pin,
            enabled: !_loading,
            onChanged: _onChanged,
          ),
        ),
        if (_loading) ...<Widget>[
          const SizedBox(height: 16),
          const LoadingView(label: 'Création du PIN en cours'),
        ],
        if (_error != null) ...<Widget>[
          const SizedBox(height: 16),
          InlineBanner(message: _error!),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.center,
            child: TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () => context.go('/login'),
              child: const Text('Retour à la connexion'),
            ),
          ),
        ],
        if (_error == null && !_loading) ...<Widget>[
          const SizedBox(height: 16),
          AppButton(
            label: 'Annuler',
            variant: AppButtonVariant.secondary,
            onPressed: () => context.go('/login'),
          ),
        ],
      ],
    );
  }
}
