import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

enum AppButtonVariant { primary, secondary, accent, danger }

/// Bouton de la charte : hauteur 56, rayon 16.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.variant = AppButtonVariant.primary,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final AppButtonVariant variant;

  static const double height = 56;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final VoidCallback? handler = enabled ? onPressed : null;

    final Color fg;
    final Color bg;
    switch (variant) {
      case AppButtonVariant.primary:
        fg = Colors.white;
        bg = AppColors.emerald;
      case AppButtonVariant.accent:
        fg = AppColors.ink;
        bg = AppColors.saffron;
      case AppButtonVariant.danger:
        fg = Colors.white;
        bg = AppColors.failedFg;
      case AppButtonVariant.secondary:
        fg = AppColors.emerald;
        bg = Colors.transparent;
    }

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    const textStyle = TextStyle(fontSize: 16, fontWeight: FontWeight.w800);

    final Widget content = loading
        ? SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5, color: fg),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: 22),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(label, textAlign: TextAlign.center),
              ),
            ],
          );

    final Widget button;
    if (variant == AppButtonVariant.secondary) {
      button = OutlinedButton(
        onPressed: handler,
        style: OutlinedButton.styleFrom(
          foregroundColor: fg,
          disabledForegroundColor: AppColors.mist,
          minimumSize: const Size.fromHeight(height),
          shape: shape,
          textStyle: textStyle,
          side: BorderSide(
            color: enabled ? AppColors.emerald : AppColors.line,
            width: 1.5,
          ),
        ),
        child: content,
      );
    } else {
      button = FilledButton(
        onPressed: handler,
        style: FilledButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          disabledBackgroundColor: AppColors.line,
          disabledForegroundColor: AppColors.mist,
          minimumSize: const Size.fromHeight(height),
          shape: shape,
          textStyle: textStyle,
        ),
        child: content,
      );
    }

    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: loading ? '$label, chargement en cours' : label,
      excludeSemantics: true,
      onTap: handler,
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: button,
      ),
    );
  }
}
