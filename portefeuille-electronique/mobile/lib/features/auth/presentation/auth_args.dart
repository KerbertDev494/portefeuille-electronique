/// Arguments passés entre les écrans du parcours d'authentification
/// (via `extra` de go_router).
class PinArgs {
  const PinArgs({required this.pinToken, required this.identifier});

  final String pinToken;
  final String identifier;
}

class VerifyArgs {
  const VerifyArgs({
    required this.identifier,
    this.debugCode,
    this.expiresIn = 0,
  });

  final String identifier;
  final String? debugCode;
  final int expiresIn;
}

class SetPinArgs {
  const SetPinArgs({required this.pinToken});

  final String pinToken;
}
