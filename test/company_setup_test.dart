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
      request.response.headers.contentType = ContentType.json;
      request.response.write('{"success":true,"data":{"name":"TPS"}}');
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
    expect(requestedPaths, ['/api/v1/public/company']);
    expect(container.read(apiBaseUrlProvider).value, fallback);
    expect(await container.read(companyNameProvider.future), 'TPS');
    expect(ApiConfig.currentBaseUrl, fallback);
    expect(
      (await SharedPreferences.getInstance()).getString(ApiBaseUrl.storageKey),
      fallback,
    );
    final restarted = ProviderContainer(retry: (count, error) => null);
    addTearDown(restarted.dispose);
    expect(await restarted.read(companyNameProvider.future), 'TPS');
    expect(requestedPaths, ['/api/v1/public/company']);
  });

  test('invalid company response does not replace the saved company', () async {
    SharedPreferences.setMockInitialValues({});
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    var valid = true;
    server.listen((request) {
      request.response.headers.contentType = ContentType.json;
      request.response.write(
        valid
            ? '{"success":true,"data":{"name":"TPS"}}'
            : '{"success":true,"data":{}}',
      );
      request.response.close();
    });
    final container = ProviderContainer(retry: (count, error) => null);
    final subscription = container.listen(companySetupProvider, (_, _) {});
    addTearDown(() async {
      subscription.close();
      container.dispose();
      ApiConfig.currentBaseUrl = '';
      await server.close(force: true);
    });
    await container.read(companySetupProvider.future);
    final url = 'http://127.0.0.1:${server.port}';
    await HttpOverrides.runWithHttpOverrides(() async {
      expect(
        await container.read(companySetupProvider.notifier).submitBaseUrl(url),
        isNull,
      );
      valid = false;
      expect(
        await container.read(companySetupProvider.notifier).submitBaseUrl(url),
        isNotNull,
      );
    }, _LocalHttpOverrides());
    expect(container.read(apiBaseUrlProvider).value, url);
    expect(await container.read(companyNameProvider.future), 'TPS');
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
