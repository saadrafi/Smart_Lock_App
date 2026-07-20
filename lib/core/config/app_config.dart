/// Static, build-time configuration.
///
/// Override the API base URL at build/run time, e.g.:
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000
///
/// Defaults are aimed at local development:
/// - Android emulator reaches the host machine via 10.0.2.2
/// - everything else (web, desktop, iOS simulator) uses localhost
class AppConfig {
  const AppConfig._();

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.122.237.198:8000',
  );
}
