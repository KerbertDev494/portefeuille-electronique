/// Configuration statique de l'application.
class AppConfig {
  AppConfig._();

  /// Nom affiché de l'application.
  static const String appName = 'Portefeuille électronique';

  /// URL de base de l'API (surchargeable via --dart-define=API_BASE_URL=...).
  /// 10.0.2.2 = machine hôte vue depuis l'émulateur Android.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api/v1',
  );

  /// Version affichée dans « À propos » (alignée sur pubspec.yaml).
  static const String appVersion = '1.0.0';

  /// Longueur du code PIN.
  static const int pinLength = 4;
}
