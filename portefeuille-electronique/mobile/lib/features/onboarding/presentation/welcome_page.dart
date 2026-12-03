import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/app_prefs.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';

class _WelcomeSlide {
  const _WelcomeSlide({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;
}

const List<_WelcomeSlide> _slides = <_WelcomeSlide>[
  _WelcomeSlide(
    icon: Icons.lock_outline,
    title: 'Votre argent, protégé',
    body:
        'Un code PIN à 4 chiffres confirme chaque opération. Après plusieurs '
        'essais incorrects, votre compte se verrouille pour vous protéger.',
  ),
  _WelcomeSlide(
    icon: Icons.swap_horiz,
    title: 'Recharger, envoyer, retirer',
    body:
        'Rechargez par Orange Money, MTN Mobile Money ou carte, envoyez de '
        'l\'argent à vos proches et retirez-le vers votre mobile money. '
        'Les frais sont affichés avant chaque confirmation.',
  ),
  _WelcomeSlide(
    icon: Icons.receipt_long_outlined,
    title: 'Reçus et notifications',
    body:
        'Chaque opération génère un reçu numérique que vous pouvez partager, '
        'et vous êtes prévenu à chaque mouvement sur votre compte.',
  ),
];

/// Écrans de bienvenue, affichés au premier lancement uniquement.
class WelcomePage extends ConsumerStatefulWidget {
  const WelcomePage({super.key});

  @override
  ConsumerState<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends ConsumerState<WelcomePage> {
  final PageController _controller = PageController();
  int _index = 0;

  bool get _isLast => _index == _slides.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await ref.read(onboardingProvider.notifier).complete();
  }

  void _next() {
    if (_isLast) {
      _finish();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: <Widget>[
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                    child: SizedBox(
                      height: 48,
                      child: _isLast
                          ? null
                          : TextButton(
                              style: TextButton.styleFrom(
                                minimumSize: const Size(48, 48),
                              ),
                              onPressed: _finish,
                              child: const Text('Passer'),
                            ),
                    ),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: _slides.length,
                    onPageChanged: (i) => setState(() => _index = i),
                    itemBuilder: (context, i) => _SlideView(
                      slide: _slides[i],
                      position: i + 1,
                      total: _slides.length,
                    ),
                  ),
                ),
                _Dots(count: _slides.length, index: _index),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                  child: AppButton(
                    label: _isLast ? 'Commencer' : 'Suivant',
                    icon: _isLast ? Icons.check : Icons.arrow_forward,
                    onPressed: _next,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SlideView extends StatelessWidget {
  const _SlideView({
    required this.slide,
    required this.position,
    required this.total,
  });

  final _WelcomeSlide slide;
  final int position;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Page $position sur $total. ${slide.title}. ${slide.body}',
      excludeSemantics: true,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 160,
                height: 160,
                decoration: BoxDecoration(
                  color: AppColors.mint,
                  borderRadius: BorderRadius.circular(48),
                  border: Border.all(color: AppColors.line),
                ),
                child: Center(
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: AppColors.forest,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Icon(slide.icon, size: 48, color: AppColors.saffron),
                  ),
                ),
              ),
              const SizedBox(height: 36),
              Text(
                slide.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                slide.body,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.5,
                  color: AppColors.mist,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Page ${index + 1} sur $count',
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: i == index ? 28 : 10,
              height: 10,
              decoration: BoxDecoration(
                color: i == index ? AppColors.emerald : AppColors.line,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
        ],
      ),
    );
  }
}
