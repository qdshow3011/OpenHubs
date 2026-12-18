import 'dart:io';
import 'dart:typed_data';

import 'package:shtong/common/constant.dart';
import 'package:shtong/common/http.dart';
import 'package:shtong/models/models.dart';
import 'package:shtong/providers/app.dart';
import 'package:shtong/providers/config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';

class _FakeCertificate implements X509Certificate {
  @override
  String get issuer => 'CN=Untrusted';

  @override
  String get subject => 'CN=example.com';

  @override
  DateTime get startValidity => DateTime(2026);

  @override
  DateTime get endValidity => DateTime(2027);

  @override
  Uint8List get der => Uint8List(0);

  @override
  String get pem => '';

  @override
  Uint8List get sha1 => Uint8List(0);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  ProviderContainer buildContainer({
    bool running = true,
    String? currentSsid,
    List<String> excludeSSIDs = const [],
    int mixedPort = 7890,
    bool checkCertificate = true,
  }) {
    final container = ProviderContainer(
      overrides: [excludeSSIDsProvider.overrideWithValue(excludeSSIDs)],
    );
    addTearDown(container.dispose);
    container.read(runTimeProvider.notifier).value = running ? 1 : null;
    container.read(currentSSIDProvider.notifier).value = currentSsid;
    container.read(patchClashConfigProvider.notifier).value =
        const PatchClashConfig().copyWith(mixedPort: mixedPort);
    container.read(appSettingProvider.notifier).value = const AppSettingProps()
        .copyWith(checkCertificate: checkCertificate);
    return container;
  }

  final remote = Uri.parse('https://example.com/path');

  test('loopback traffic always bypasses the proxy', () {
    final container = buildContainer();

    expect(
      ShtongHttpOverrides.findProxyFor(
        container,
        Uri.parse('http://$localhost:9090/ui'),
      ),
      'DIRECT',
    );
  });

  test('routes through the mixed port while the core is running', () {
    final container = buildContainer(mixedPort: 7891);

    expect(
      ShtongHttpOverrides.findProxyFor(container, remote),
      'PROXY localhost:7891; DIRECT',
    );
  });

  test('carries credentials when local authentication is enabled', () {
    final container = buildContainer();
    container.read(networkSettingProvider.notifier).value = const NetworkProps()
        .copyWith(
          authentication: const AuthenticationProps(
            enable: true,
            username: 'user',
            password: 'pass',
          ),
        );

    expect(
      ShtongHttpOverrides.findProxyFor(container, remote),
      'PROXY user:pass@localhost:7890; DIRECT',
    );

    container.read(networkSettingProvider.notifier).value = const NetworkProps()
        .copyWith(
          authentication: const AuthenticationProps(
            enable: false,
            username: 'user',
          ),
        );
    expect(
      ShtongHttpOverrides.findProxyFor(container, remote),
      'PROXY localhost:7890; DIRECT',
    );
  });

  test('bypasses the proxy when the core is not running', () {
    final container = buildContainer(running: false);

    expect(ShtongHttpOverrides.findProxyFor(container, remote), 'DIRECT');
  });

  test('bypasses the proxy on an excluded SSID', () {
    final container = buildContainer(
      currentSsid: 'Office Wi-Fi',
      excludeSSIDs: const ['Office Wi-Fi'],
    );

    expect(ShtongHttpOverrides.findProxyFor(container, remote), 'DIRECT');
  });

  test('keeps proxying when the current SSID is not excluded', () {
    final container = buildContainer(
      currentSsid: 'Home Wi-Fi',
      excludeSSIDs: const ['Office Wi-Fi'],
    );

    expect(
      ShtongHttpOverrides.findProxyFor(container, remote),
      'PROXY localhost:7890; DIRECT',
    );
  });

  test('the panel domain goes direct first while the core runs', () {
    final container = buildContainer();

    expect(
      ShtongHttpOverrides.findProxyFor(
        container,
        Uri.parse('https://aaa.getbesthubs.com/api/v1/user/ai/chat'),
      ),
      'DIRECT; PROXY localhost:7890',
    );
  });

  test('an untrusted certificate is rejected by default', () {
    final container = buildContainer();

    expect(
      ShtongHttpOverrides.allowBadCertificate(
        container,
        _FakeCertificate(),
        'example.com',
        443,
      ),
      isFalse,
    );
  });

  test('turning the check off accepts an untrusted certificate', () {
    final container = buildContainer(checkCertificate: false);

    expect(
      ShtongHttpOverrides.allowBadCertificate(
        container,
        _FakeCertificate(),
        'example.com',
        443,
      ),
      isTrue,
    );
  });
}
