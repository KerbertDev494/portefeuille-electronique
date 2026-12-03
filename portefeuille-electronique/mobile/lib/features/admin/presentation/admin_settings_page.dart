import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_chip.dart';
import '../data/admin_repository.dart';
import '../domain/admin_models.dart';
import 'admin_providers.dart';
import 'admin_widgets.dart';

/// Paramètres système (GET / PUT admin/settings).
class AdminSettingsPage extends ConsumerWidget {
  const AdminSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(adminSettingsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: SafeArea(
        child: async.when(
          loading: () => const LoadingView(),
          error: (e, _) => ErrorView.from(
            e,
            onRetry: () => ref.invalidate(adminSettingsProvider),
          ),
          data: (settings) {
            if (settings.isEmpty) {
              return const EmptyView(
                icon: Icons.tune,
                title: 'Aucun paramètre',
              );
            }
            return _SettingsForm(settings: settings);
          },
        ),
      ),
    );
  }
}

class _SettingsForm extends ConsumerStatefulWidget {
  const _SettingsForm({required this.settings});

  final List<AdminSetting> settings;

  @override
  ConsumerState<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends ConsumerState<_SettingsForm> {
  /// Paramètres dont la valeur minimale est 1 (0 n'aurait pas de sens).
  static const Set<String> _atLeastOne = <String>{
    'max_per_transaction',
    'max_per_day',
    'max_balance',
    'pin_max_attempts',
    'pin_lock_minutes',
    'code_validity_minutes',
  };

  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _controllers =
      <String, TextEditingController>{
    for (final s in widget.settings)
      s.name: TextEditingController(text: s.value.toString()),
  };
  late Map<String, int> _initial = <String, int>{
    for (final s in widget.settings) s.name: s.value,
  };
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  String? _validate(String name, String? value) {
    final v = int.tryParse((value ?? '').trim());
    if (v == null) return 'Saisissez un nombre entier.';
    if (v < 0) return 'La valeur doit être positive.';
    if (_atLeastOne.contains(name) && v < 1) {
      return 'La valeur doit être au moins 1.';
    }
    return null;
  }

  Map<String, int> _changed() {
    final changed = <String, int>{};
    _controllers.forEach((name, c) {
      final v = int.tryParse(c.text.trim());
      if (v != null && v != _initial[name]) changed[name] = v;
    });
    return changed;
  }

  int? _valueOf(String name) {
    final c = _controllers[name];
    return c == null ? null : int.tryParse(c.text.trim());
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final perTx = _valueOf('max_per_transaction');
    final perDay = _valueOf('max_per_day');
    if (perTx != null && perDay != null && perTx > perDay) {
      setState(() => _error =
          'Le plafond par transaction ne peut pas dépasser le plafond par jour.');
      return;
    }

    final changed = _changed();
    if (changed.isEmpty) {
      setState(() => _error = null);
      showAdminSnack(context, 'Aucune modification à enregistrer.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final updated =
          await ref.read(adminRepositoryProvider).updateSettings(changed);
      if (!mounted) return;
      setState(() {
        _saving = false;
        if (updated.isNotEmpty) {
          _initial = <String, int>{for (final s in updated) s.name: s.value};
        } else {
          _initial = <String, int>{..._initial, ...changed};
        }
      });
      showAdminSnack(context, 'Paramètres enregistrés.');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = adminErrorMessage(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        const InlineBanner(
          kind: StatusKind.info,
          message:
              'Ces valeurs s\'appliquent immédiatement à toutes les '
              'opérations. Chaque modification est tracée dans le journal '
              'd\'audit.',
        ),
        const SizedBox(height: 16),
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (final s in widget.settings) ...<Widget>[
                AppTextField(
                  controller: _controllers[s.name]!,
                  label: s.description.isEmpty ? s.name : s.description,
                  helperText: s.name,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  maxLength: 9,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  validator: (v) => _validate(s.name, v),
                ),
                const SizedBox(height: 14),
              ],
            ],
          ),
        ),
        if (_error != null) ...<Widget>[
          InlineBanner(message: _error!),
          const SizedBox(height: 14),
        ],
        AppButton(
          label: 'Enregistrer',
          icon: Icons.save_outlined,
          loading: _saving,
          onPressed: _save,
        ),
      ],
    );
  }
}
