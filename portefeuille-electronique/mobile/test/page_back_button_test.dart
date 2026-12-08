import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:portefeuille_electronique/core/widgets/page_back_button.dart';

void main() {
  testWidgets('revient à la page précédente', (tester) async {
    final router = GoRouter(
      initialLocation: '/home',
      routes: <RouteBase>[
        GoRoute(
          path: '/home',
          builder: (context, state) => Scaffold(
            body: TextButton(
              onPressed: () => context.push('/details'),
              child: const Text('Ouvrir'),
            ),
          ),
        ),
        GoRoute(
          path: '/details',
          builder: (context, state) => Scaffold(
            appBar: AppBar(
              leading: const PageBackButton(fallbackLocation: '/home'),
            ),
            body: const Text('Détails'),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();
    expect(find.text('Détails'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Ouvrir'), findsOneWidget);
  });

  testWidgets(
      'utilise une destination de repli quand il n’y a pas d’historique',
      (tester) async {
    final router = GoRouter(
      initialLocation: '/login',
      routes: <RouteBase>[
        GoRoute(
          path: '/login',
          builder: (context, state) => Scaffold(
            appBar: AppBar(
              leading: const PageBackButton(fallbackLocation: '/welcome'),
            ),
            body: const Text('Connexion'),
          ),
        ),
        GoRoute(
          path: '/welcome',
          builder: (context, state) => const Scaffold(
            body: Text('Bienvenue'),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.text('Bienvenue'), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
  });
}
