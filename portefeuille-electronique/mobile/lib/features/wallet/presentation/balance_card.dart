import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../domain/wallet.dart';

/// Carte de solde vert forêt avec bouton œil.
class BalanceCard extends StatelessWidget {
  const BalanceCard({
    super.key,
    required this.wallet,
    required this.hidden,
    required this.onToggle,
    required this.onRetry,
  });

  final BalanceView wallet;
  final bool hidden;
  final VoidCallback onToggle;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: 'wallet-balance-card',
      child: Material(
        color: Colors.transparent,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[AppColors.forest, AppColors.emerald],
            ),
          ),
          clipBehavior: Clip.antiAlias,
          padding: const EdgeInsets.fromLTRB(20, 16, 8, 20),
          child: _content(),
        ),
      ),
    );
  }

  Widget _content() {
    final w = wallet.data;
    if (wallet.loading && w == null) {
      return const SizedBox(
        height: 96,
        child: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }
    if (w == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Solde indisponible',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18),
          ),
          const SizedBox(height: 4),
          Text(
            wallet.errorMessage ?? 'Impossible de charger le solde.',
            style: const TextStyle(color: AppColors.mint),
          ),
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.saffron,
              minimumSize: const Size(48, 48),
            ),
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
          ),
        ],
      );
    }

    final amountText = hidden ? Formatters.maskedFcfa() : Formatters.fcfa(w.balance);
    final updated = w.updatedAt == null
        ? null
        : 'Mis à jour le ${Formatters.dateTime(w.updatedAt!)}';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Semantics(
            container: true,
            liveRegion: true,
            label: hidden ? 'Solde masqué' : 'Solde disponible : $amountText',
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Solde disponible',
                  style: TextStyle(color: AppColors.mint, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: FittedBox(
                    key: ValueKey<String>(amountText),
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      amountText,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                if (updated != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    updated,
                    style: const TextStyle(color: AppColors.mint, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: hidden ? 'Afficher le solde' : 'Masquer le solde',
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          color: Colors.white,
          onPressed: onToggle,
          icon: Icon(hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
        ),
      ],
    );
  }
}

/// Vue simplifiée d'un AsyncValue<Wallet> (évite d'exposer Riverpod au widget).
class BalanceView {
  const BalanceView({this.data, this.loading = false, this.errorMessage});

  final Wallet? data;
  final bool loading;
  final String? errorMessage;
}
