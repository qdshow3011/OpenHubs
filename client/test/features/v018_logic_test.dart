import 'package:shtong/features/xboard/api_client.dart';
import 'package:shtong/features/xboard/v018_logic.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('default panel is www.getopenhubs.com', () {
    expect(defaultPanelBaseUrl, 'https://www.getopenhubs.com');
  });

  test('legacy besthubs saved address migrates, openhubs kept', () {
    expect(
      migratePanelBaseUrl('https://aaa.getbesthubs.com'),
      'https://www.getopenhubs.com',
    );
    expect(
      migratePanelBaseUrl('https://aaa.getopenhubs.com'),
      'https://aaa.getopenhubs.com',
    );
    expect(migratePanelBaseUrl(''), 'https://www.getopenhubs.com');
  });

  test('failover switches both ways, custom host untouched', () {
    final failover = ApiHostFailover();
    final www = Uri.parse('https://www.getopenhubs.com/api/v1/user/info');
    expect(failover.rewrite(www), www);
    expect(failover.markActiveFailed(www), isTrue);
    expect(failover.rewrite(www).host, 'api2.getopenhubs.com');
    expect(failover.retryHostFor(www), 'api2.getopenhubs.com');
    final api2 = Uri.parse('https://api2.getopenhubs.com/api/v1/user/info');
    expect(failover.markActiveFailed(api2), isTrue);
    expect(failover.onBackup, isFalse);
    expect(failover.retryHostFor(api2), 'www.getopenhubs.com');
    final custom = Uri.parse('https://example.com/api');
    expect(failover.markActiveFailed(custom), isFalse);
    expect(failover.rewrite(custom), custom);
  });

  test('latest json urls are official openhubs only', () {
    expect(
      latestJsonUrls().first,
      'https://api2.getopenhubs.com/downloads/latest-openhubs.json',
    );
    expect(
      latestJsonUrls().every((u) => u.contains('getopenhubs.com')),
      isTrue,
    );
  });

  test('sync failure notice keeps last data wording', () {
    expect(syncFailureNotice('DioException 503'), contains('已保留上次数据'));
    expect(syncFailureNotice('SocketException'), contains('已保留上次数据'));
    expect(
      syncStatusText(busy: false, lastSyncAt: null, syncError: 'x'),
      contains('已保留上次数据'),
    );
  });

  test('startup subscription and probe gates', () {
    expect(
      shouldLoadSubscriptionNow(authed: true, manualDisconnected: true),
      isTrue,
    );
    expect(
      shouldLoadSubscriptionNow(authed: false, manualDisconnected: false),
      isFalse,
    );
    expect(probeGate(authed: false, hasNodes: true), ProbeGate.loginFirst);
    expect(probeGate(authed: true, hasNodes: false), ProbeGate.noNodes);
    expect(shouldResetCoreTraffic(coreConnected: false), isFalse);
    expect(autoChainMayContinue(manualSceneChosen: true), isFalse);
  });
}
