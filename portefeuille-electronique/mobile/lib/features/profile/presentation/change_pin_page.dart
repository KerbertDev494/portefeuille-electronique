import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/pin_pad.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_chip.dart';
import '../data/profile_repository.dart';

/// Changement de PIN en 3 étapes : ancien, nouveau, confirmation.
class ChangePinPage extends ConsumerStatefulWidget {
  const ChangePinPage({super.key});

  @override
  ConsumerState<ChangePinPage> createState() => _ChangePinPageState();
}

class _ChangePinPageState extends ConsumerState<ChangePinPage> {
  int _step = 0; // 0 ancien, 1 nouveau, 2 confirmation
  String _pin = '';
  String _oldPin = '';
  String _newPin = '';
  bool _loading = false;
  bool _locked = false;
  String? _error;

  static const _titles = <String>[
    'Saisissez votre PIN actuel',
    'Choisissez un nouveau PIN',
    'Confirmez le nouveau PIN',
  ];

  void _onChanged(String value) {
    setState(() {
      _pin = value;
      _error = null;
    });
    if (value.length < AppConfig.pinLength) return;

    switch (_step) {
      case 0:
        setState(() {
          _oldPin = value;
          _pin = '';
          _step = 1;
        });
      case 1:
        setState(() {
          _newPin = value;
          _pin = '';
          _step = 2;
        });
      default:
        if (value == _newPin) {
          _submit();
        } else {
          setState(() {
            _pin = '';
            _newPin = '';
            _step = 1;
            _error = 'Les deux codes ne correspondent pas. Recommencez.';
          });
        }
    }
  }

  Future<void> _submit() async {
    setState(() => _loading = true);
    try {
      await ref
          .read(profileRepositoryProvider)
          .changePin(oldPin: _oldPin, newPin: _newPin);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Code PIN modifié.')),
      );
      context.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _pin = '';
        _oldPin = '';
        _newPin = '';
        _step = 0;
        _locked = e.isAccountLocked;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Changer le PIN')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: <Widget>[
            Center(
              child: Semantics(
                header: true,
                liveRegion: true,
                child: Text(
                  _titles[_step],
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Center(
              child: Text(
                'Étape ${_step + 1} sur 3',
                style: const TextStyle(color: AppColors.mist),
              ),
            ),
            const SizedBox(height: 24),
            Center(
              child: PinPad(
                value: _pin,
                enabled: !_loading && !_locked,
                onChanged: _onChanged,
              ),
            ),
            if (_loading) ...<Widget>[
              const SizedBox(height: 16),
              const LoadingView(label: 'Modification du PIN'),
            ],
            if (_error != null) ...<Widget>[
              const SizedBox(height: 16),
              InlineBanner(
                message: _error!,
                kind: _locked ? StatusKind.pending : StatusKind.failed,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
