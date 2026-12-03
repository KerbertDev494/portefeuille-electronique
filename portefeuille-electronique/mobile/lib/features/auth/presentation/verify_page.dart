import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/auth_layout.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_chip.dart';
import '../data/auth_repository.dart';
import 'auth_args.dart';

/// Saisie du code de vérification reçu par SMS / e-mail.
class VerifyPage extends ConsumerStatefulWidget {
  const VerifyPage({super.key, required this.args});

  final VerifyArgs args;

  @override
  ConsumerState<VerifyPage> createState() => _VerifyPageState();
}

class _VerifyPageState extends ConsumerState<VerifyPage> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  bool _loading = false;
  bool _resending = false;
  String? _error;
  String? _debugCode;
  int _expiresIn = 0;

  @override
  void initState() {
    super.initState();
    _debugCode = widget.args.debugCode;
    _expiresIn = widget.args.expiresIn;
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final pinToken = await ref.read(authRepositoryProvider).verify(
            identifier: widget.args.identifier,
            code: _code.text.trim(),
          );
      if (!mounted) return;
      setState(() => _loading = false);
      context.go('/set-pin', extra: SetPinArgs(pinToken: pinToken));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  Future<void> _resend() async {
    setState(() {
      _resending = true;
      _error = null;
    });
    try {
      final info =
          await ref.read(authRepositoryProvider).resendCode(widget.args.identifier);
      if (!mounted) return;
      setState(() {
        _resending = false;
        _debugCode = info.debugCode;
        _expiresIn = info.expiresIn;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Un nouveau code vient d\'être envoyé.')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _resending = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final minutes = (_expiresIn / 60).ceil();
    return AuthLayout(
      showBack: true,
      title: 'Vérification',
      subtitle: 'Saisissez le code envoyé à ${widget.args.identifier}.'
          '${minutes > 0 ? ' Il est valable $minutes minute${minutes > 1 ? 's' : ''}.' : ''}',
      children: <Widget>[
        if (_debugCode != null) ...<Widget>[
          InlineBanner(
            kind: StatusKind.info,
            message: 'Mode développement : votre code est $_debugCode',
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () => setState(() => _code.text = _debugCode ?? ''),
              child: const Text('Remplir le code automatiquement'),
            ),
          ),
          const SizedBox(height: 8),
        ],
        Form(
          key: _formKey,
          child: AppTextField(
            controller: _code,
            label: 'Code de vérification',
            prefixIcon: Icons.pin_outlined,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            maxLength: 8,
            autofillHints: const <String>[AutofillHints.oneTimeCode],
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.digitsOnly,
            ],
            onFieldSubmitted: (_) => _submit(),
            validator: (v) => (v == null || v.trim().length < 4)
                ? 'Saisissez le code reçu.'
                : null,
          ),
        ),
        if (_error != null) ...<Widget>[
          const SizedBox(height: 16),
          InlineBanner(message: _error!),
        ],
        const SizedBox(height: 24),
        AppButton(
          label: 'Vérifier',
          icon: Icons.verified_outlined,
          loading: _loading,
          onPressed: _submit,
        ),
        const SizedBox(height: 12),
        AppButton(
          label: 'Renvoyer le code',
          icon: Icons.refresh,
          variant: AppButtonVariant.secondary,
          loading: _resending,
          onPressed: _loading ? null : _resend,
        ),
      ],
    );
  }
}
