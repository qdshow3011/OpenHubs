import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/quick_connect/logic.dart';
import 'package:shtong/features/quick_connect/scenario.dart';
import 'package:shtong/features/quick_connect/state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../helpers/preferences.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/l10n/l10n.dart';
import 'package:shtong/models/models.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Proxy _proxy(String name) => Proxy(name: name, type: 'ss');

Group _group(String name, List<String> nodes, {bool? hidden, String? now}) {
  return Group(
    type: GroupType.Selector,
    name: name,
    hidden: hidden,
    now: now,
    all: [for (final node in nodes) _proxy(node)],
  );
}

void main() {
  test('a manual scene pick is not overwritten by the stored load', () async {
    await mockPreferences({'overseasScenario': 'streaming'});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    // User picks the default before the async load lands.
    container
        .read(overseasScenarioProvider.notifier)
        .select(OverseasScenario.general);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(container.read(overseasScenarioProvider), OverseasScenario.general);
  });

  group('plain-language modes', () {
    test('Chinese labels map to the existing core modes', () {
      final l10n = lookupAppLocalizations(const Locale('zh'));
      expect(l10n.modeSmartRouting, '智能分流');
      expect(l10n.modeGlobalProxy, '全局代理');
      expect(l10n.modeDirectConnection, '直连');
      expect(l10n.manualSelection, '手动选择');
      expect(l10n.modeSmartRoutingDesc, isNotEmpty);
      expect(l10n.modeGlobalProxyDesc, isNotEmpty);
      expect(l10n.modeDirectConnectionDesc, isNotEmpty);
    });

    test('English labels map to the existing core modes', () {
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(l10n.modeSmartRouting, 'Smart routing');
      expect(l10n.modeGlobalProxy, 'Global proxy');
      expect(l10n.modeDirectConnection, 'Direct');
      expect(l10n.manualSelection, 'Manual selection');
    });
  });

  group('account summary', () {
    test('loading and signed out cannot import; signed in can', () {
      expect(
        accountSummaryOf(initialized: false, authed: false, busy: false).kind,
        AccountSummaryKind.loading,
      );
      final signedOut = accountSummaryOf(
        initialized: true,
        authed: false,
        busy: false,
      );
      expect(signedOut.kind, AccountSummaryKind.signedOut);
      expect(signedOut.canImport, isFalse);
      // Balance billing: login alone is enough, no plan state remains.
      final signedIn = accountSummaryOf(
        initialized: true,
        authed: true,
        busy: true,
        balanceCents: 12345,
        bootstrap: const XboardBootstrap(accountStatus: 'active'),
      );
      expect(signedIn.kind, AccountSummaryKind.signedIn);
      expect(signedIn.canImport, isTrue);
      expect(signedIn.balanceCents, 12345);
      expect(signedIn.accountStatus, 'active');
      expect(signedIn.busy, isTrue);
    });
  });

  group('current selection', () {
    final groups = [
      _group('Hidden', ['A'], hidden: true),
      _group('Auto', ['B', 'C']),
      _group('GLOBAL', ['D']),
    ];

    test('direct mode has no node', () {
      expect(
        currentSelectionOf(
          mode: Mode.direct,
          groups: groups,
          selectedMap: const {'Auto': 'B'},
        ),
        isNull,
      );
    });

    test('global mode prefers the GLOBAL group', () {
      expect(
        currentSelectionOf(
          mode: Mode.global,
          groups: groups,
          selectedMap: const {'Auto': 'B', 'GLOBAL': 'D'},
        ),
        (group: 'GLOBAL', node: 'D'),
      );
    });

    test('smart routing uses the first visible selected group', () {
      expect(
        currentSelectionOf(
          mode: Mode.rule,
          groups: groups,
          selectedMap: const {'Hidden': 'A', 'Auto': 'C'},
        ),
        (group: 'Auto', node: 'C'),
      );
    });
  });

  group('proxy marks', () {
    test('stored lists are sanitized and capped', () {
      final marks = ProxyMarks.fromLists(
        favorites: ['A', '', 'A', 'B'],
        recent: [for (var i = 0; i < 20; i++) 'N$i', 'N0'],
      );
      expect(marks.favorites, {'A', 'B'});
      expect(marks.recent.length, ProxyMarks.recentLimit);
      expect(marks.recent.first, 'N0');
    });

    test('favorite toggles and recent dedupes to the front', () {
      var marks = const ProxyMarks().toggleFavorite('A');
      expect(marks.isFavorite('A'), isTrue);
      marks = marks.toggleFavorite('A');
      expect(marks.isFavorite('A'), isFalse);
      marks = marks.recordRecent('A').recordRecent('B').recordRecent('A');
      expect(marks.recent, ['A', 'B']);
      expect(marks.recordRecent(''), same(marks));
    });

    test('favorites then recent rise, delay order kept inside bands', () {
      final proxies = [
        _proxy('slow'),
        _proxy('fav2'),
        _proxy('recent'),
        _proxy('fav1'),
        _proxy('fast'),
      ];
      final marks = ProxyMarks.fromLists(
        favorites: ['fav1', 'fav2'],
        recent: ['recent'],
      );
      expect(
        prioritizeMarkedProxies(proxies, marks).map((proxy) => proxy.name),
        ['fav2', 'fav1', 'recent', 'slow', 'fast'],
      );
      expect(prioritizeMarkedProxies(proxies, const ProxyMarks()), proxies);
    });
  });

  group('diagnostics summary', () {
    DiagnosticSummary summarize({
      bool panelUrlSet = true,
      bool authed = true,
      bool hasSubscriptionProfile = true,
      bool running = true,
      int? currentDelayMs = 42,
      bool dnsEnabled = true,
      bool systemProxyEnabled = true,
      bool tunEnabled = false,
      int mixedPort = 7890,
      int socksPort = 7890,
    }) {
      return summarizeDiagnostics(
        panelUrlSet: panelUrlSet,
        authed: authed,
        hasSubscriptionProfile: hasSubscriptionProfile,
        running: running,
        currentDelayMs: currentDelayMs,
        dnsEnabled: dnsEnabled,
        systemProxyEnabled: systemProxyEnabled,
        tunEnabled: tunEnabled,
        mixedPort: mixedPort,
        socksPort: socksPort,
      );
    }

    test(
      'all ready when panel, subscription, delay, DNS, takeover, ports ok',
      () {
        final summary = summarize();
        expect(summary.allReady, isTrue);
        expect(summary.firstNextKey, isNull);
        expect(summary.items.length, 6);
      },
    );

    test('missing panel URL points at login first', () {
      final summary = summarize(panelUrlSet: false, authed: false);
      expect(summary.allReady, isFalse);
      expect(summary.firstNextKey, 'login');
    });

    test('missing subscription points at import', () {
      expect(summarize(hasSubscriptionProfile: false).firstNextKey, 'import');
    });

    test('delay timeout and unknown delay give plain next steps', () {
      expect(summarize(currentDelayMs: -1).firstNextKey, 'delayTest');
      expect(
        summarize(currentDelayMs: null, running: false).firstNextKey,
        'start',
      );
      expect(summarize(currentDelayMs: null).firstNextKey, 'delayTest');
    });

    test('takeover off and invalid port are not ready', () {
      final takeover = summarize(systemProxyEnabled: false);
      expect(
        takeover.items
            .firstWhere((item) => item.kind == DiagnosticKind.takeover)
            .status,
        DiagnosticStatus.unknown,
      );
      expect(summarize(mixedPort: 0).firstNextKey, 'start');
    });
  });

  group('xboard node metadata', () {
    test('matches by exact name only and formats rates', () {
      const nodes = [
        XboardNode(id: 1, name: 'Tokyo', rate: 1.5, isOnline: true),
        XboardNode(id: 2, name: 'Osaka', rate: 2),
      ];
      expect(xboardNodeFor('Tokyo', nodes)?.isOnline, isTrue);
      expect(xboardNodeFor('tokyo', nodes), isNull);
      expect(formatProxyRate(1), '1');
      expect(formatProxyRate(1.5), '1.5');
      expect(formatProxyRate(1.25), '1.25');
    });
  });
}
