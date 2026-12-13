import 'dart:io';

import 'package:shtong/common/common.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/models/models.dart';
import 'package:shtong/providers/config.dart';
import 'package:shtong/providers/state.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ShtongHttpOverrides extends HttpOverrides {
  final ProviderContainer _container;

  ShtongHttpOverrides(this._container);

  static const _coreRootsAsset =
      'core/Clash.Meta/component/ca/ca-certificates.crt';

  /// The bundle the core embeds; only release CI fills it.
  static Future<void> trustCoreRoots() async {
    try {
      final data = await rootBundle.load(_coreRootsAsset);
      if (data.lengthInBytes == 0) return;
      SecurityContext.defaultContext.setTrustedCertificatesBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
    } catch (e) {
      commonPrint.log(
        'trustCoreRoots error ${compactError(e)}',
        logLevel: LogLevel.warning,
      );
    }
  }

  static String findProxyFor(ProviderContainer container, Uri url) {
    return findProxyForReader(container.read, url);
  }

  static String findProxyForReader(ProviderReader read, Uri url) {
    if ([localhost].contains(url.host)) {
      return 'DIRECT';
    }
    final isStart = read(isStartProvider);
    final suspend = read(suspendProvider);
    if (!isStart || suspend) return 'DIRECT';
    final mixedPort = read(
      patchClashConfigProvider.select((state) => state.mixedPort),
    );
    final authentication = read(
      networkSettingProvider.select((state) => state.authentication),
    );
    final credentials = authentication.credentials;
    final userInfo = credentials.isNotEmpty ? '${credentials.first}@' : '';
    final proxy = 'PROXY ${userInfo}localhost:$mixedPort';
    // Plan4 item 4: the panel/AI control plane must not depend on the
    // selected node (or a core that claims to run but never opened its
    // mixed port, as on iOS) to reach its own server, so it goes
    // direct first and falls back to the proxy. Everything else keeps
    // the proxy first, with DIRECT behind it for a dead mixed port.
    if (url.host == 'getbesthubs.com' ||
        url.host.endsWith('.getbesthubs.com')) {
      return 'DIRECT; $proxy';
    }
    return '$proxy; DIRECT';
  }

  static bool allowBadCertificate(
    ProviderContainer container,
    X509Certificate certificate,
    String host,
    int port,
  ) {
    return allowBadCertificateForReader(
      container.read,
      certificate,
      host,
      port,
    );
  }

  static bool allowBadCertificateForReader(
    ProviderReader read,
    X509Certificate certificate,
    String host,
    int port,
  ) {
    final checkCertificate = read(
      appSettingProvider.select((state) => state.checkCertificate),
    );
    commonPrint.log(
      'untrusted certificate for $host:$port issued by ${certificate.issuer}, '
      'check: $checkCertificate',
      logLevel: LogLevel.warning,
    );
    return !checkCertificate;
  }

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context);
    client.badCertificateCallback = (certificate, host, port) =>
        allowBadCertificate(_container, certificate, host, port);
    client.findProxy = (url) => findProxyFor(_container, url);
    return client;
  }
}
