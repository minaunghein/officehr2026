import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:office_hr/core/config/api_config.dart';
import 'package:office_hr/core/network/network_providers.dart';
import 'package:office_hr/features/auth/presentation/providers/auth_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _LocalHttpOverrides extends HttpOverrides {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('TPS checks and persists the configured fallback URL', () async {
    SharedPreferences.setMockInitialValues({});
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final requestedPaths = <String>[];
    server.listen((request) {
      requestedPaths.add(request.uri.path);
      request.response.statusCode = 200;
      request.response.close();
    });
    final previousFallback = ApiConfig.fallbackBaseUrl;
    final fallback = 'http://127.0.0.1:${server.port}';
    ApiConfig.fallbackBaseUrl = fallback;
    final container = ProviderContainer(retry: (count, error) => null);
    final subscription = container.listen(companySetupProvider, (_, _) {});
    addTearDown(() async {
      subscription.close();
      container.dispose();
      ApiConfig.fallbackBaseUrl = previousFallback;
      ApiConfig.currentBaseUrl = '';
      await server.close(force: true);
    });

    await container.read(companySetupProvider.future);
    final result = await HttpOverrides.runWithHttpOverrides(
      () => container
          .read(companySetupProvider.notifier)
          .submitBaseUrl('  TpS  '),
      _LocalHttpOverrides(),
    );

    expect(result, isNull);
    expect(requestedPaths, ['/api/v1/health']);
    expect(container.read(apiBaseUrlProvider).value, fallback);
    expect(ApiConfig.currentBaseUrl, fallback);
    expect(
      (await SharedPreferences.getInstance()).getString(ApiBaseUrl.storageKey),
      fallback,
    );
  });

  test(
    'TPS does not use a made-up host when the fallback is missing',
    () async {
      SharedPreferences.setMockInitialValues({});
      final previousFallback = ApiConfig.fallbackBaseUrl;
      ApiConfig.fallbackBaseUrl = '';
      final container = ProviderContainer(retry: (count, error) => null);
      final subscription = container.listen(companySetupProvider, (_, _) {});
      addTearDown(() {
        subscription.close();
        container.dispose();
        ApiConfig.fallbackBaseUrl = previousFallback;
        ApiConfig.currentBaseUrl = '';
      });

      await container.read(companySetupProvider.future);
      final result = await container
          .read(companySetupProvider.notifier)
          .submitBaseUrl('tps');
      expect(result, isNotNull);
      expect(container.read(apiBaseUrlProvider).value, isNull);
    },
  );
}
