import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/quick_connect/logic.dart';
import 'package:shtong/features/xboard/api_client.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('bootstrap parsing', () {
    test('parses the agreed contract', () {
      final bootstrap = XboardBootstrap.fromJson({
        'user': {
          'email': 'a@example.com',
          'plan_name': 'Pro',
          'expired_at': 1893456000,
          'transfer_enable': 1000,
          'u': 100,
          'd': 200,
          'device_limit': 3,
        },
        'subscription': {
          'status': 'active',
          'expired_at': 1893456000,
          'traffic_exhausted': false,
        },
        'nodes': [
          {
            'id': 1,
            'name': 'Tokyo 01',
            'type': 'ss',
            'rate': '1.5',
            'tags': 'fast,JP',
            'online': true,
            'maintenance': false,
            'sort': 2,
            'region': '日本',
          },
        ],
        'announcements': [
          {'id': 7, 'title': 'Hi', 'content': 'Body', 'created_at': 1700000000},
        ],
        'service': {'support_url': 'https://example.invalid'},
      });
      expect(bootstrap.email, 'a@example.com');
      expect(bootstrap.planName, 'Pro');
      expect(bootstrap.deviceLimit, 3);
      expect(bootstrap.nodes.single.rate, 1.5);
      expect(bootstrap.nodes.single.tags, ['fast', 'JP']);
      expect(bootstrap.nodes.single.isOnline, isTrue);
      expect(bootstrap.announcements.single.title, 'Hi');
      expect(bootstrap.service['support_url'], isNotNull);
    });

    test('tolerates missing and mistyped fields', () {
      final bootstrap = XboardBootstrap.fromJson({
        'user': 'nope',
        'nodes': [
          {'name': 'Osaka', 'online': 1, 'maintenance': 1},
          'junk',
        ],
        'announcements': null,
      });
      expect(bootstrap.hasUser, isFalse);
      expect(bootstrap.nodes.single.maintenance, isTrue);
      expect(bootstrap.nodes.single.isOnline, isFalse);
      expect(bootstrap.announcements, isEmpty);
      expect(XboardBootstrap.fromJson(const {}).nodes, isEmpty);
    });

    test('preset panel is the shipped service address', () {
      expect(defaultPanelBaseUrl, 'https://aaa.getbesthubs.com');
      expect(isValidPanelBaseUrl(defaultPanelBaseUrl), isTrue);
    });
  });

  group('node catalog', () {
    final groups = [
      const Group(
        type: GroupType.Selector,
        name: 'Proxy',
        now: 'Tokyo 01',
        all: [
          Proxy(name: 'Tokyo 01', type: 'ss'),
          Proxy(name: 'HK 01', type: 'ss'),
          Proxy(name: 'DIRECT', type: 'direct'),
        ],
      ),
    ];
    final panel = [
      const XboardNode(
        id: 1,
        name: 'Tokyo 01',
        rate: 2,
        isOnline: true,
        region: '日本',
      ),
      const XboardNode(id: 2, name: 'HK 01', rate: 1, isOnline: false),
      const XboardNode(id: 3, name: 'SG 01', rate: 1, isOnline: true),
    ];

    test('merges subscription and panel nodes by name', () {
      final catalog = buildNodeCatalog(
        groups: groups,
        selectedMap: const {'Proxy': 'Tokyo 01'},
        panelNodes: panel,
        delays: const {'Tokyo 01': 80, 'HK 01': 30},
        marks: ProxyMarks.fromLists(favorites: ['HK 01']),
      );
      expect(catalog.map((node) => node.name), ['Tokyo 01', 'HK 01', 'SG 01']);
      expect(catalog.first.selected, isTrue);
      expect(catalog.first.rate, 2);
      expect(catalog.first.region, '日本');
      // Offline is a ranking signal only: upstream nodes never report
      // it, so it must not make the node ineligible.
      expect(catalog[1].usable, isTrue);
      expect(catalog[1].favorite, isTrue);
      expect(catalog[1].region, '香港');
      expect(catalog.last.inSubscription, isFalse);
      expect(catalog.last.region, '新加坡');
    });

    test('search, sort, grouping and auto select', () {
      final catalog = buildNodeCatalog(
        groups: groups,
        selectedMap: const {},
        panelNodes: panel,
        delays: const {'Tokyo 01': 80, 'HK 01': 30},
      );
      expect(filterCatalog(catalog, 'tokyo').single.name, 'Tokyo 01');
      expect(filterCatalog(catalog, '香港').single.name, 'HK 01');
      expect(sortCatalog(catalog, NodeSort.rate).map((node) => node.name), [
        'HK 01',
        'Tokyo 01',
        'SG 01',
      ]);
      expect(
        groupCatalogByRegion(catalog).keys,
        containsAll(['日本', '香港', '新加坡']),
      );
      expect(autoSelectNode(catalog)?.name, 'HK 01');
    });

    test('region codes match whole tokens only', () {
      expect(regionOfNode(name: 'AUS Sydney'), '澳大利亚');
      expect(regionOfNode(name: 'US Los Angeles'), '美国');
      expect(regionOfNode(name: '硅谷 01'), '美国');
      expect(regionOfNode(name: '纽约 01'), '美国');
      expect(regionOfNode(region: '日本', name: '硅谷 01'), '日本');
      expect(regionOfNode(tags: const ['JP'], name: 'Node 1'), '日本');
      expect(regionOfNode(name: 'Node 1'), '其他');
    });

    test('empty reasons are plain next steps', () {
      expect(
        nodeEmptyReason(
          authed: false,
          hasPlan: false,
          hasSubscriptionProfile: false,
          catalogCount: 0,
        ),
        NodeEmptyReason.signedOut,
      );
      expect(
        nodeEmptyReason(
          authed: true,
          hasPlan: false,
          hasSubscriptionProfile: false,
          catalogCount: 0,
        ),
        NodeEmptyReason.noPlan,
      );
      expect(
        nodeEmptyReason(
          authed: true,
          hasPlan: true,
          hasSubscriptionProfile: false,
          catalogCount: 0,
        ),
        NodeEmptyReason.notSynced,
      );
      expect(
        nodeEmptyReason(
          authed: true,
          hasPlan: true,
          hasSubscriptionProfile: true,
          catalogCount: 0,
        ),
        NodeEmptyReason.noNodes,
      );
      expect(
        nodeEmptyReason(
          authed: false,
          hasPlan: false,
          hasSubscriptionProfile: false,
          catalogCount: 2,
        ),
        NodeEmptyReason.none,
      );
    });
  });

  group('subscription health', () {
    final now = DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000);

    test('expired, exhausted and device limit win over ok', () {
      expect(
        subscriptionHealth(
          authed: true,
          subscribe: const XboardSubscribe(
            expiredAt: 1600000000,
            subscribeUrl: 'x',
          ),
          now: now,
        ),
        SubscriptionHealth.expired,
      );
      expect(
        subscriptionHealth(
          authed: true,
          bootstrap: const XboardBootstrap(
            planName: 'Pro',
            transferEnable: 100,
            upload: 60,
            download: 40,
            trafficExhausted: true,
          ),
          now: now,
        ),
        SubscriptionHealth.trafficExhausted,
      );
      expect(
        subscriptionHealth(
          authed: true,
          subscribe: const XboardSubscribe(deviceLimit: 2, subscribeUrl: 'x'),
          deviceCount: 3,
          now: now,
        ),
        SubscriptionHealth.deviceLimitReached,
      );
      expect(
        subscriptionHealth(
          authed: true,
          subscribe: const XboardSubscribe(
            expiredAt: 1893456000,
            transferEnable: 100,
            upload: 10,
            subscribeUrl: 'x',
            plan: XboardPlan(id: 1, name: 'Pro'),
          ),
          now: now,
        ),
        SubscriptionHealth.ok,
      );
    });

    test('banned, no_plan status and unlimited traffic flag', () {
      expect(
        subscriptionHealth(authed: true, banned: true, now: now),
        SubscriptionHealth.banned,
      );
      expect(
        subscriptionHealth(
          authed: true,
          bootstrap: const XboardBootstrap(subscriptionStatus: 'no_plan'),
          now: now,
        ),
        SubscriptionHealth.noPlan,
      );
      // Unlimited plan (quota 0): a stale exhausted flag must not block.
      expect(
        subscriptionHealth(
          authed: true,
          bootstrap: const XboardBootstrap(
            planName: 'Pro',
            trafficExhausted: true,
          ),
          now: now,
        ),
        SubscriptionHealth.ok,
      );
    });
  });

  group('retrying', () {
    test('retries then succeeds, and rethrows after attempts', () async {
      var calls = 0;
      final value = await retrying(() async {
        calls++;
        if (calls < 2) throw Exception('boom');
        return 42;
      }, wait: (_) async {});
      expect(value, 42);
      expect(calls, 2);
      await expectLater(
        retrying<int>(
          () async => throw Exception('boom'),
          attempts: 2,
          wait: (_) async {},
        ),
        throwsException,
      );
    });
  });
}
