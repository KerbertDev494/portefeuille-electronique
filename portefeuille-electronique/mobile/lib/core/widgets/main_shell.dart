import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/auth_controller.dart';
import '../../features/notifications/presentation/notifications_controller.dart';
import '../theme/app_colors.dart';

/// Coque avec navigation basse : Accueil, Historique, Notifications, Profil
/// et, pour le rôle `admin` uniquement, Admin (5e branche du routeur).
class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  /// L'onglet Admin (index 4) n'existe pas pour un utilisateur ordinaire.
  static int _selected(int index, bool isAdmin) {
    final count = isAdmin ? 5 : 4;
    return index < count ? index : 0;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadCountProvider).valueOrNull ?? 0;
    final isAdmin = ref.watch(authControllerProvider).user?.role == 'admin';

    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selected(shell.currentIndex, isAdmin),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.mint,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (index) {
          if (index == 2) ref.invalidate(unreadCountProvider);
          shell.goBranch(index, initialLocation: index == shell.currentIndex);
        },
        destinations: <NavigationDestination>[
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: AppColors.emerald),
            label: 'Accueil',
          ),
          const NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long, color: AppColors.emerald),
            label: 'Historique',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              child: const Icon(Icons.notifications_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              child: const Icon(Icons.notifications, color: AppColors.emerald),
            ),
            label: 'Notifications',
            tooltip: unread > 0 ? 'Notifications, $unread non lues' : 'Notifications',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: AppColors.emerald),
            label: 'Profil',
          ),
          if (isAdmin)
            const NavigationDestination(
              icon: Icon(Icons.admin_panel_settings_outlined),
              selectedIcon:
                  Icon(Icons.admin_panel_settings, color: AppColors.emerald),
              label: 'Admin',
            ),
        ],
      ),
    );
  }
}
