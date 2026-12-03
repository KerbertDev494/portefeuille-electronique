import 'package:flutter/material.dart';

import '../../../core/widgets/auth_layout.dart';
import '../../../core/widgets/state_views.dart';

/// Écran affiché pendant la restauration de la session.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: EdgeInsets.all(24),
              child: BrandHeader(),
            ),
            Expanded(child: LoadingView(label: 'Ouverture de votre session')),
          ],
        ),
      ),
    );
  }
}
