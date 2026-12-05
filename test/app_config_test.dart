import 'package:flutter_test/flutter_test.dart';
import 'package:kpp_haladii_ostap_opt_3_autoservice/core/config/app_config.dart';

void main() {
  group('AppConfig', () {
    tearDown(() {
      AppConfig.configure(defaultEnv: 'dev');
    });

    test('configures dev environment defaults', () {
      AppConfig.configure(defaultEnv: 'dev');

      expect(AppConfig.appEnv, 'dev');
      expect(AppConfig.isDev, isTrue);
      expect(AppConfig.isProd, isFalse);
      expect(AppConfig.appName, 'AutoLog (DEV)');
      expect(AppConfig.enableLogging, isTrue);
      expect(AppConfig.showEnvBanner, isTrue);
    });

    test('configures prod environment defaults', () {
      AppConfig.configure(defaultEnv: 'prod');

      expect(AppConfig.appEnv, 'prod');
      expect(AppConfig.isDev, isFalse);
      expect(AppConfig.isProd, isTrue);
      expect(AppConfig.appName, 'AutoLog');
      expect(AppConfig.enableLogging, isFalse);
      expect(AppConfig.showEnvBanner, isFalse);
    });
  });
}
