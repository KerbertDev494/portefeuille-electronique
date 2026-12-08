import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/auth_layout.dart';
import '../../../core/widgets/state_views.dart';
import 'auth_args.dart';
import 'auth_controller.dart';

/// Connexion, étape 1 : identifiant + mot de passe.
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final identifier = _identifier.text.trim();
    try {
      final pinToken = await ref
          .read(authControllerProvider.notifier)
          .login(identifier, _password.text);
      if (!mounted) return;
      setState(() => _loading = false);
      context.push(
        '/pin',
        extra: PinArgs(pinToken: pinToken, identifier: identifier),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      showBack: true,
      title: 'Connexion',
      subtitle:
          'Saisissez votre e-mail ou numéro de téléphone et votre mot de passe. '
          'Vous saisirez ensuite votre code PIN.',
      children: <Widget>[
        Form(
          key: _formKey,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                AppTextField(
                  controller: _identifier,
                  label: 'E-mail ou téléphone',
                  prefixIcon: Icons.person_outline,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const <String>[AutofillHints.username],
                  validator: Validators.identifier,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _password,
                  label: 'Mot de passe',
                  prefixIcon: Icons.lock_outline,
                  obscure: true,
                  textInputAction: TextInputAction.done,
                  autofillHints: const <String>[AutofillHints.password],
                  onFieldSubmitted: (_) => _submit(),
                  validator: (v) => Validators.requiredField(
                    v,
                    message: 'Saisissez votre mot de passe.',
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_error != null) ...<Widget>[
          const SizedBox(height: 16),
          InlineBanner(message: _error!),
        ],
        const SizedBox(height: 24),
        AppButton(
          label: 'Continuer',
          icon: Icons.arrow_forward,
          loading: _loading,
          onPressed: _submit,
        ),
        const SizedBox(height: 12),
        Center(
          child: TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: _loading ? null : () => context.push('/register'),
            child: const Text('Pas encore de compte ? Créer un compte'),
          ),
        ),
      ],
    );
  }
}
