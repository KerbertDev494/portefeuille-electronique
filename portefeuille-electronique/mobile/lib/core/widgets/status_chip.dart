import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Familles de statut de la charte.
enum StatusKind { success, pending, failed, info }

extension StatusKindStyle on StatusKind {
  Color get foreground {
    switch (this) {
      case StatusKind.success:
        return AppColors.successFg;
      case StatusKind.pending:
        return AppColors.pendingFg;
      case StatusKind.failed:
        return AppColors.failedFg;
      case StatusKind.info:
        return AppColors.infoFg;
    }
  }

  Color get background {
    switch (this) {
      case StatusKind.success:
        return AppColors.successBg;
      case StatusKind.pending:
        return AppColors.pendingBg;
      case StatusKind.failed:
        return AppColors.failedBg;
      case StatusKind.info:
        return AppColors.infoBg;
    }
  }

  IconData get icon {
    switch (this) {
      case StatusKind.success:
        return Icons.check_circle_outline;
      case StatusKind.pending:
        return Icons.schedule;
      case StatusKind.failed:
        return Icons.cancel_outlined;
      case StatusKind.info:
        return Icons.info_outline;
    }
  }
}

/// Pastille de statut : icône + libellé (jamais la couleur seule).
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.kind, required this.label});

  final StatusKind kind;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Statut : $label',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: kind.background,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(kind.icon, size: 16, color: kind.foreground),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: kind.foreground,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
