import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class PageBackButton extends StatelessWidget {
  const PageBackButton({
    super.key,
    this.fallbackLocation = '/welcome',
  });

  final String fallbackLocation;

  @override
  Widget build(BuildContext context) {
    return BackButton(
      onPressed: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(fallbackLocation);
        }
      },
    );
  }
}
