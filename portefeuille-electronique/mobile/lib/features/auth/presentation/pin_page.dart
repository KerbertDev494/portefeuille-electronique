import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/auth_layout.dart';
import '../../../core/widgets/pin_pad.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_chip.dart';
import 'auth_args.dart';
import 'auth_controller.dart';

/// Connexion, étape 2 : code PIN.
class PinPage extends ConsumerStatefulWidget {
  const PinPage({super.key, required this.args});

  final PinArgs args;

  @override
  ConsumerState<PinPage> createState() => _PinPageState();
}

class _PinPageState extends ConsumerState<PinPage> {
  String _pin = '';
  bool _loading = false;
  bool _locked = false;
  String? _error;

  void _onChanged(String value) {
    setState(() {
      _pin = value;
      _error = null;
    });
    if (value.length == AppConfig.pinLength) {
      _submit(value);
    }
  }

  Future<void> _submit(String pin) async {
    setState(() => _loading = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .verifyPin(pinToken: widget.args.pinToken, pin: pin);
      // Succès : le routeur redirige vers l'accueil (cette page est retirée).
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _pin = '';
        _locked = e.isAccountLocked;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      showBack: true,
      title: 'Code PIN',
      subtitle: 'Saisissez votre code PIN pour accéder à votre compte '
          '(${widget.args.identifier}).',
      children: <Widget>[
        Center(
          child: PinPad(
            value: _pin,
            enabled: !_loading && !_locked,
            onChanged: _onChanged,
          ),
        ),
        if (_loading) ...<Widget>[
          const SizedBox(height: 16),
          const LoadingView(label: 'Vérification du PIN'),
        ],
        if (_error != null) ...<Widget>[
          const SizedBox(height: 16),
          InlineBanner(
            message: _error!,
            kind: _locked ? StatusKind.pending : StatusKind.failed,
          ),
        ],
        const SizedBox(height: 16),
        Center(
          child: TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => context.go('/login'),
            child: const Text('Retour à la connexion'),
          ),
        ),
      ],
    );
  }
}
