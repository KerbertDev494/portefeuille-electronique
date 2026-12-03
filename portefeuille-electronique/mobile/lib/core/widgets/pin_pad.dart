import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../theme/app_colors.dart';

/// Pavé numérique + indicateur de points pour la saisie du PIN.
///
/// Composant contrôlé : [value] contient les chiffres déjà saisis,
/// [onChanged] reçoit la nouvelle valeur.
class PinPad extends StatelessWidget {
  const PinPad({
    super.key,
    required this.value,
    required this.onChanged,
    this.length = AppConfig.pinLength,
    this.enabled = true,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final int length;
  final bool enabled;

  void _press(String digit) {
    if (!enabled || value.length >= length) return;
    onChanged(value + digit);
  }

  void _backspace() {
    if (!enabled || value.isEmpty) return;
    onChanged(value.substring(0, value.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    const rows = <List<String>>[
      <String>['1', '2', '3'],
      <String>['4', '5', '6'],
      <String>['7', '8', '9'],
      <String>['', '0', '<'],
    ];

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _Dots(count: value.length, length: length),
          const SizedBox(height: 24),
          for (final row in rows)
            Row(
              children: <Widget>[
                for (final key in row)
                  Expanded(child: _buildKey(key)),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildKey(String key) {
    if (key.isEmpty) return const SizedBox(height: 68);
    if (key == '<') {
      return _KeyButton(
        semanticLabel: 'Effacer le dernier chiffre',
        onTap: enabled ? _backspace : null,
        child: const Icon(Icons.backspace_outlined, size: 26),
      );
    }
    return _KeyButton(
      semanticLabel: 'Chiffre $key',
      onTap: enabled ? () => _press(key) : null,
      child: Text(
        key,
        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.length});

  final int count;
  final int length;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Code PIN : $count chiffre${count > 1 ? 's' : ''} saisi${count > 1 ? 's' : ''} sur $length',
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          for (var i = 0; i < length; i++)
            Container(
              width: 18,
              height: 18,
              margin: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < count ? AppColors.emerald : Colors.transparent,
                border: Border.all(color: AppColors.emerald, width: 2),
              ),
            ),
        ],
      ),
    );
  }
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({
    required this.semanticLabel,
    required this.onTap,
    required this.child,
  });

  final String semanticLabel;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(5),
      child: Semantics(
        button: true,
        enabled: onTap != null,
        label: semanticLabel,
        excludeSemantics: true,
        onTap: onTap,
        child: Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.line),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: SizedBox(
              height: 58,
              child: Center(
                child: DefaultTextStyle.merge(
                  style: TextStyle(
                    color: onTap == null ? AppColors.mist : AppColors.ink,
                  ),
                  child: IconTheme.merge(
                    data: IconThemeData(
                      color: onTap == null ? AppColors.mist : AppColors.ink,
                    ),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
