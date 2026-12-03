import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/presentation/admin_audit_page.dart';
import '../../features/admin/presentation/admin_dashboard_page.dart';
import '../../features/admin/presentation/admin_settings_page.dart';
import '../../features/admin/presentation/admin_transactions_page.dart';
import '../../features/admin/presentation/admin_users_page.dart';
import '../../features/auth/presentation/auth_args.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/auth/presentation/pin_page.dart';
import '../../features/auth/presentation/register_page.dart';
import '../../features/auth/presentation/set_pin_page.dart';
import '../../features/auth/presentation/splash_page.dart';
import '../../features/auth/presentation/verify_page.dart';
import '../../features/notifications/presentation/notifications_page.dart';
import '../../features/onboarding/presentation/welcome_page.dart';
import '../../features/profile/presentation/change_password_page.dart';
import '../../features/profile/presentation/change_pin_page.dart';
import '../../features/profile/presentation/profile_page.dart';
import '../../features/transactions/domain/transaction.dart';
import '../../features/transactions/domain/transaction_draft.dart';
import '../../features/transactions/presentation/confirm_page.dart';
import '../../features/transactions/presentation/history_page.dart';
import '../../features/transactions/presentation/receipt_page.dart';
import '../../features/transactions/presentation/recharge_page.dart';
import '../../features/transactions/presentation/transfer_page.dart';
import '../../features/transactions/presentation/withdraw_page.dart';
import '../../features/wallet/presentation/home_page.dart';
import '../../features/wallet/presentation/receive_page.dart';
import '../storage/app_prefs.dart';
import '../widgets/main_shell.dart';

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Routes accessibles sans session.
const Set<String> _publicRoutes = <String>{
  '/login',
  '/register',
  '/verify',
  '/set-pin',
  '/pin',
};

final routerProvider = Provider<GoRouter>((ref) {
  // Notifie le routeur à chaque changement d'état d'authentification.
  final refresh = ValueNotifier<int>(0);
  ref.listen<AuthState>(authControllerProvider, (previous, next) {
    refresh.value++;
  });
  ref.listen<OnboardingStatus>(onboardingProvider, (previous, next) {
    refresh.value++;
  });

  final router = GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final status = auth.status;
      final onboarding = ref.read(onboardingProvider);
      final location = state.matchedLocation;

      switch (status) {
        case AuthStatus.unknown:
          return location == '/splash' ? null : '/splash';
        case AuthStatus.unauthenticated:
          if (onboarding == OnboardingStatus.unknown) {
            return location == '/splash' ? null : '/splash';
          }
          if (onboarding == OnboardingStatus.notSeen) {
            return location == '/welcome' ? null : '/welcome';
          }
          if (location == '/welcome') return '/login';
          return _publicRoutes.contains(location) ? null : '/login';
        case AuthStatus.authenticated:
          if (_publicRoutes.contains(location) ||
              location == '/splash' ||
              location == '/welcome') {
            return '/home';
          }
          // Espace admin : réservé au rôle `admin`.
          if (location.startsWith('/admin') && auth.user?.role != 'admin') {
            return '/home';
          }
          return null;
      }
    },
    routes: <RouteBase>[
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: '/welcome',
        builder: (context, state) => const WelcomePage(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: '/verify',
        redirect: (context, state) =>
            state.extra is VerifyArgs ? null : '/login',
        builder: (context, state) =>
            VerifyPage(args: state.extra! as VerifyArgs),
      ),
      GoRoute(
        path: '/set-pin',
        redirect: (context, state) =>
            state.extra is SetPinArgs ? null : '/login',
        builder: (context, state) =>
            SetPinPage(args: state.extra! as SetPinArgs),
      ),
      GoRoute(
        path: '/pin',
        redirect: (context, state) =>
            state.extra is PinArgs ? null : '/login',
        builder: (context, state) => PinPage(args: state.extra! as PinArgs),
      ),

      // Coque principale avec navigation basse.
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => MainShell(shell: shell),
        branches: <StatefulShellBranch>[
          StatefulShellBranch(routes: <RouteBase>[
            GoRoute(
              path: '/home',
              builder: (context, state) => const HomePage(),
            ),
          ]),
          StatefulShellBranch(routes: <RouteBase>[
            GoRoute(
              path: '/history',
              builder: (context, state) => const HistoryPage(),
            ),
          ]),
          StatefulShellBranch(routes: <RouteBase>[
            GoRoute(
              path: '/notifications',
              builder: (context, state) => const NotificationsPage(),
            ),
          ]),
          StatefulShellBranch(routes: <RouteBase>[
            GoRoute(
              path: '/profile',
              builder: (context, state) => const ProfilePage(),
            ),
          ]),
          // Branche réservée aux administrateurs (garde dans `redirect`,
          // onglet affiché seulement si role == 'admin' dans MainShell).
          StatefulShellBranch(routes: <RouteBase>[
            GoRoute(
              path: '/admin',
              builder: (context, state) => const AdminDashboardPage(),
              routes: <RouteBase>[
                GoRoute(
                  path: 'users',
                  builder: (context, state) => const AdminUsersPage(),
                ),
                GoRoute(
                  path: 'transactions',
                  builder: (context, state) => const AdminTransactionsPage(),
                ),
                GoRoute(
                  path: 'settings',
                  builder: (context, state) => const AdminSettingsPage(),
                ),
                GoRoute(
                  path: 'audit',
                  builder: (context, state) => const AdminAuditPage(),
                ),
              ],
            ),
          ]),
        ],
      ),

      // Écrans plein écran au-dessus de la coque.
      GoRoute(
        path: '/recharge',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const RechargePage(),
      ),
      GoRoute(
        path: '/transfer',
        parentNavigatorKey: _rootKey,
        builder: (context, state) {
          final extra = state.extra;
          return TransferPage(
            initialRecipient: extra is String ? extra : null,
          );
        },
      ),
      GoRoute(
        path: '/receive',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const ReceivePage(),
      ),
      GoRoute(
        path: '/withdraw',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const WithdrawPage(),
      ),
      GoRoute(
        path: '/confirm',
        parentNavigatorKey: _rootKey,
        redirect: (context, state) =>
            state.extra is TransactionDraft ? null : '/home',
        builder: (context, state) =>
            ConfirmPage(draft: state.extra! as TransactionDraft),
      ),
      GoRoute(
        path: '/receipt/:id',
        parentNavigatorKey: _rootKey,
        builder: (context, state) {
          final extra = state.extra;
          return ReceiptPage(
            id: state.pathParameters['id'] ?? '',
            initial: extra is Transaction ? extra : null,
          );
        },
      ),
      GoRoute(
        path: '/change-password',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const ChangePasswordPage(),
      ),
      GoRoute(
        path: '/change-pin',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const ChangePinPage(),
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
