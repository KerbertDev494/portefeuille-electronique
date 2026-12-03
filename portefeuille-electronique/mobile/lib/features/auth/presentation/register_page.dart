import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/auth_layout.dart';
import '../../../core/widgets/state_views.dart';
import '../data/auth_repository.dart';
import 'auth_args.dart';

/// Inscription : identifiant, nom complet, mot de passe.
class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  final _fullName = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _identifier.dispose();
    _fullName.dispose();
    _password.dispose();
    _confirm.dispose();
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
      final info = await ref.read(authRepositoryProvider).register(
            identifier: identifier,
            fullName: _fullName.text.trim(),
            password: _password.text,
          );
      if (!mounted) return;
      setState(() => _loading = false);
      context.push(
        '/verify',
        extra: VerifyArgs(
          identifier: identifier,
          debugCode: info.debugCode,
          expiresIn: info.expiresIn,
        ),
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
      title: 'Créer un compte',
      subtitle:
          'Un code de vérification vous sera envoyé, puis vous créerez votre code PIN à 4 chiffres.',
      children: <Widget>[
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AppTextField(
                controller: _fullName,
                label: 'Nom complet',
                prefixIcon: Icons.badge_outlined,
                keyboardType: TextInputType.name,
                textInputAction: TextInputAction.next,
                validator: Validators.fullName,
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _identifier,
                label: 'E-mail ou téléphone',
                hint: '+237677123456',
                prefixIcon: Icons.alternate_email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                validator: Validators.identifier,
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _password,
                label: 'Mot de passe',
                helperText: '8 caractères minimum.',
                prefixIcon: Icons.lock_outline,
                obscure: true,
                textInputAction: TextInputAction.next,
                validator: Validators.password,
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _confirm,
                label: 'Confirmer le mot de passe',
                prefixIcon: Icons.lock_outline,
                obscure: true,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                validator: (v) =>
                    v == _password.text ? null : 'Les mots de passe ne correspondent pas.',
              ),
            ],
          ),
        ),
        if (_error != null) ...<Widget>[
          const SizedBox(height: 16),
          InlineBanner(message: _error!),
        ],
        const SizedBox(height: 24),
        AppButton(
          label: 'Recevoir mon code',
          icon: Icons.sms_outlined,
          loading: _loading,
          onPressed: _submit,
        ),
      ],
    );
  }
}
