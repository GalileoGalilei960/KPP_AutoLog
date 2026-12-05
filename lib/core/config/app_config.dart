/// Конфігурація середовища виконання застосунку (`dev` або `prod`).
///
/// Значення зчитуються з параметрів збирання (`--dart-define` або
/// `--dart-define-from-file=config/env.<env>.json`), а за їх відсутності
/// визначаються через [configure] точкою входу (`main_dev.dart` / `main_prod.dart`).
class AppConfig {
  static const String _rawAppEnv = String.fromEnvironment('APP_ENV');
  static const String _rawAppName = String.fromEnvironment('APP_NAME');
  static const String _rawApiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const bool _hasEnableLogging = bool.hasEnvironment('ENABLE_LOGGING');
  static const bool _rawEnableLogging = bool.fromEnvironment(
    'ENABLE_LOGGING',
    defaultValue: true,
  );
  static const bool _hasShowEnvBanner = bool.hasEnvironment('SHOW_ENV_BANNER');
  static const bool _rawShowEnvBanner = bool.fromEnvironment(
    'SHOW_ENV_BANNER',
    defaultValue: true,
  );

  static String _fallbackEnv = 'dev';

  /// Встановлює середовище за замовчуванням, якщо `APP_ENV` не передано через `--dart-define`.
  static void configure({required String defaultEnv}) {
    _fallbackEnv = defaultEnv;
  }

  /// Активне середовище (`dev` або `prod`).
  static String get appEnv =>
      _rawAppEnv.isNotEmpty ? _rawAppEnv : _fallbackEnv;

  /// Чи є поточне середовище середовищем розробки (`dev`).
  static bool get isDev => appEnv == 'dev' || appEnv == 'development';

  /// Чи є поточне середовище production-середовищем (`prod`).
  static bool get isProd => appEnv == 'prod' || appEnv == 'production';

  /// Назва застосунку залежно від середовища.
  static String get appName => _rawAppName.isNotEmpty
      ? _rawAppName
      : (isDev ? 'AutoLog (DEV)' : 'AutoLog');

  /// Базова URL-адреса API.
  static String get apiBaseUrl => _rawApiBaseUrl.isNotEmpty
      ? _rawApiBaseUrl
      : 'https://firestore.googleapis.com/v1';

  /// Чи увімкнено діагностичне логування при запуску.
  static bool get enableLogging =>
      _hasEnableLogging ? _rawEnableLogging : isDev;

  /// Чи відображати банер середовища у верхньому куті інтерфейсу.
  static bool get showEnvBanner =>
      _hasShowEnvBanner ? _rawShowEnvBanner : isDev;
}
