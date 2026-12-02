import 'package:flutter_test/flutter_test.dart';
import 'package:office_hr/core/config/app_config.dart';

void main() {
  test('explicit flavor selects its config independently of build mode', () {
    for (final isRelease in [false, true]) {
      expect(
        AppConfig.configFileNameForFlavor('dev', isRelease: isRelease),
        'dev.json',
      );
      expect(
        AppConfig.configFileNameForFlavor('prod', isRelease: isRelease),
        'prod.json',
      );
    }
  });

  test('missing flavor falls back to build mode', () {
    expect(
      AppConfig.configFileNameForFlavor(null, isRelease: false),
      'dev.json',
    );
    expect(
      AppConfig.configFileNameForFlavor(null, isRelease: true),
      'prod.json',
    );
  });
}
