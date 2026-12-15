import 'dart:io';

import 'package:shtong/common/common.dart';
import 'package:shtong/core/controller.dart';
import 'package:shtong/core/interface.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/models/models.dart';
import 'package:shtong/providers/action.dart';
import 'package:shtong/providers/app.dart';
import 'package:shtong/providers/config.dart';
import 'package:shtong/providers/core.dart';
import 'package:shtong/providers/database.dart';
import 'package:shtong/state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:yaml/yaml.dart';

import '../helpers/app_paths.dart';
import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

class _MockCoreHandlerInterface extends Mock implements CoreHandlerInterface {}

class _RecordingSetupAction extends SetupAction {
  @override
  void applyProfileDebounce({bool silence = false, bool force = false}) {}
}

class _RecordingClashProvidersAction extends ClashProvidersAction {
  @override
  Future<void> applyIfReferenced(
    ProviderKind kind,
    Set<String> labels, {
    bool force = false,
  }) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory home;
  late _MockCoreHandlerInterface core;
  late ProviderContainer container;

  setUpAll(() async {
    loadAppLocalizations(const Locale('en'));
    home = Directory.systemTemp.createTempSync('shtong-profiles-action-');
    await useAppPaths(home);
  });

  tearDownAll(() {
    if (home.existsSync()) home.deleteSync(recursive: true);
  });

  setUp(() {
    core = _MockCoreHandlerInterface();
    when(() => core.validateConfig(any())).thenAnswer((_) async => null);
    when(() => core.clearEffect(any())).thenAnswer((_) async {});
    container = ProviderContainer(
      overrides: [
        profilesProvider.overrideWith(TestProfiles.new),
        coreHandlerProvider.overrideWithValue(CoreController.scoped(core)),
      ],
    );
    addTearDown(container.dispose);
    globalState.container = container;
  });

  void decodesTo(String link, List<Map<String, dynamic>> proxies) {
    when(
      () => core.decodeShareLinks([link]),
    ).thenAnswer((_) async => [proxies]);
  }

  Future<void> pumpHost(WidgetTester tester) async {
    const size = Size(1200, 1000);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    container.read(viewSizeProvider.notifier).value = size;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(child: SizedBox()),
      ),
    );
  }

  Future<List<Map>> savedProxies(Profile profile) async {
    final config = loadYaml(await (await profile.file).readAsString()) as Map;
    return [for (final proxy in config['proxies'] as List) proxy as Map];
  }

  group('addProfileFromLink with a share link', () {
    test('saves a file profile named after the proxy it holds', () async {
      const link = 'vless://id@hk.example.com:443#HK';
      decodesTo(link, [
        {'name': 'HK', 'type': 'vless', 'server': 'hk.example.com'},
      ]);

      await container
          .read(profilesActionProvider.notifier)
          .addProfileFromLink(link);

      final profile = container.read(profilesProvider).single;
      expect(profile.type, ProfileType.file);
      expect(profile.url, isEmpty);
      expect(profile.label, 'HK');
      expect(await savedProxies(profile), [
        {'name': 'HK', 'type': 'vless', 'server': 'hk.example.com'},
      ]);
      verify(() => core.validateConfig(any())).called(1);
    });

    test('names an unnamed proxy after its server', () async {
      const link = 'ss://YWVzLTEyOC1nY206cGFzcw@ss.example.com:8388';
      decodesTo(link, [
        {'name': '', 'type': 'ss', 'server': 'ss.example.com'},
      ]);

      await container
          .read(profilesActionProvider.notifier)
          .addProfileFromLink(link, label: 'Mine');

      final profile = container.read(profilesProvider).single;
      expect(profile.label, 'Mine');
      expect((await savedProxies(profile)).single['name'], 'ss.example.com');
    });

    test('moves a proxy off a name mihomo reserves', () async {
      const link = 'trojan://pass@t.example.com:443#DIRECT';
      decodesTo(link, [
        {'name': 'DIRECT', 'type': 'trojan', 'server': 't.example.com'},
      ]);

      await container
          .read(profilesActionProvider.notifier)
          .addProfileFromLink(link);

      final profile = container.read(profilesProvider).single;
      expect((await savedProxies(profile)).single['name'], 'DIRECT-01');
    });

    testWidgets('reports a link no proxy can be read from and adds nothing', (
      tester,
    ) async {
      const link = 'vmess://not-base64';
      decodesTo(link, const []);
      await pumpHost(tester);

      await container
          .read(profilesActionProvider.notifier)
          .addProfileFromLink(link);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(find.text(currentAppLocalizations.shareLinksInvalid), findsOne);
      expect(container.read(profilesProvider), isEmpty);
      verifyNever(() => core.validateConfig(any()));
    });
  });

  group('addProfilesFromLinks with share links', () {
    const links = [
      'vless://id@hk.example.com:443#HK',
      'trojan://pass@hk2.example.com:443#HK',
      'ss://YWVzLTEyOC1nY206cGFzcw@ss.example.com:8388',
    ];

    test('makes one profile of all their proxies', () async {
      when(() => core.decodeShareLinks(links)).thenAnswer(
        (_) async => [
          [
            {'name': 'HK', 'type': 'vless', 'server': 'hk.example.com'},
          ],
          [
            {'name': 'HK', 'type': 'trojan', 'server': 'hk2.example.com'},
          ],
          [
            {'name': '', 'type': 'ss', 'server': 'ss.example.com'},
          ],
        ],
      );

      await container
          .read(profilesActionProvider.notifier)
          .addProfilesFromLinks(links);

      final profile = container.read(profilesProvider).single;
      expect(profile.type, ProfileType.file);
      expect(
        profile.label,
        currentAppLocalizations.proxiesProfileLabel('HK', 3),
      );
      expect(
        [for (final proxy in await savedProxies(profile)) proxy['name']],
        ['HK', 'HK-01', 'ss.example.com'],
      );
      verify(() => core.decodeShareLinks(links)).called(1);
    });

    testWidgets('names the link no proxy can be read from and adds nothing', (
      tester,
    ) async {
      when(() => core.decodeShareLinks(links)).thenAnswer(
        (_) async => [
          [
            {'name': 'HK', 'type': 'vless', 'server': 'hk.example.com'},
          ],
          const [],
          [
            {'name': '', 'type': 'ss', 'server': 'ss.example.com'},
          ],
        ],
      );
      await pumpHost(tester);

      await container
          .read(profilesActionProvider.notifier)
          .addProfilesFromLinks(links);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      final l10n = currentAppLocalizations;
      expect(
        find.text(
          l10n.failedItem(links.first, l10n.shareLinkUnreadable(links[1])),
        ),
        findsOne,
      );
      expect(container.read(profilesProvider), isEmpty);
      verifyNever(() => core.validateConfig(any()));
    });
  });

  group('panel profile governance', () {
    late HttpServer server;
    late List<String> requestedPaths;

    const subscription = '''
proxies:
  - {name: HK-01, type: ss, server: hk.example.com, port: 8388, cipher: aes-128-gcm, password: x}
proxy-groups:
  - {name: kaisheng, type: select, proxies: [HK-01]}
''';

    setUp(() async {
      globalState.packageInfo = PackageInfo(
        appName: 'BestHubs',
        packageName: 'io.shtong.app',
        version: '0.9.7',
        buildNumber: '2026110446',
      );
      final bindingOverrides = HttpOverrides.current;
      HttpOverrides.global = null;
      request.resetHttpClientsForTesting();
      addTearDown(() {
        HttpOverrides.global = bindingOverrides;
        request.resetHttpClientsForTesting();
      });
      requestedPaths = [];
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((httpRequest) async {
        requestedPaths.add(httpRequest.uri.path);
        final response = httpRequest.response;
        if (httpRequest.uri.path == '/s/new-token') {
          response.write(subscription);
        } else {
          // A rotated-out token is gone from the panel: 403 forever.
          response.statusCode = HttpStatus.forbidden;
          response.write('token is error');
        }
        await response.close();
      });
    });

    String panelUrl(String token) => 'http://127.0.0.1:${server.port}/s/$token';

    ProviderContainer governanceContainer(
      List<Profile> profiles,
      int? currentId,
    ) {
      final governance = ProviderContainer(
        overrides: [
          profilesProvider.overrideWith(() => TestProfiles(profiles)),
          coreHandlerProvider.overrideWithValue(CoreController.scoped(core)),
          currentProfileIdProvider.overrideWithBuild((_, _) => currentId),
          setupActionProvider.overrideWith(_RecordingSetupAction.new),
          clashProvidersActionProvider.overrideWith(
            _RecordingClashProvidersAction.new,
          ),
        ],
      );
      addTearDown(governance.dispose);
      globalState.container = governance;
      return governance;
    }

    test('stalePanelProfiles picks same-host token copies only', () {
      final keeper = Profile.normal(label: 'kaisheng', url: panelUrl('new'));
      final zombie = Profile.normal(label: 'kaisheng', url: panelUrl('old'));
      final thirdParty = Profile.normal(
        label: 'other',
        url: 'https://other.example.com/s/keepme',
      );
      final tokenless = Profile.normal(
        label: 'plain',
        url: 'http://127.0.0.1:${server.port}/plain',
      );
      final custom = Profile.custom(label: 'mine');
      expect(
        stalePanelProfiles(
          profiles: [keeper, zombie, thirdParty, tokenless, custom],
          subscribeUrl: panelUrl('new'),
          keepId: keeper.id,
        ),
        [zombie],
      );
    });

    test(
      'upsert removes the rotated-out copy, keeps one panel profile',
      () async {
        final keeper = Profile.normal(
          label: 'kaisheng',
          url: panelUrl('new-token'),
        );
        final zombie = Profile.normal(
          label: 'kaisheng',
          url: panelUrl('old-token'),
        );
        final thirdParty = Profile.normal(
          label: 'other',
          url: 'https://other.example.com/s/keepme',
        );
        final governance = governanceContainer([
          keeper,
          zombie,
          thirdParty,
        ], keeper.id);

        final updated = await governance
            .read(profilesActionProvider.notifier)
            .upsertProfileFromLink(
              panelUrl('new-token'),
              label: 'kaisheng',
              makeCurrent: true,
            );

        expect(updated?.id, keeper.id);
        expect(governance.read(profilesProvider).map((profile) => profile.id), [
          keeper.id,
          thirdParty.id,
        ]);
        expect(governance.read(currentProfileIdProvider), keeper.id);
        expect(requestedPaths, ['/s/new-token']);
      },
    );

    test(
      'upsert adopts the old-token profile when the token rotated',
      () async {
        final old = Profile.normal(
          label: 'kaisheng',
          url: panelUrl('old-token'),
        ).copyWith(selectedMap: const {'kaisheng': 'HK-01'});
        final older = Profile.normal(
          label: 'kaisheng',
          url: panelUrl('older-token'),
        );
        final governance = governanceContainer([old, older], old.id);

        final updated = await governance
            .read(profilesActionProvider.notifier)
            .upsertProfileFromLink(
              panelUrl('new-token'),
              label: 'kaisheng',
              makeCurrent: true,
            );

        expect(updated?.id, old.id);
        expect(updated?.url, panelUrl('new-token'));
        expect(updated?.selectedMap, {'kaisheng': 'HK-01'});
        expect(governance.read(profilesProvider), hasLength(1));
        expect(governance.read(currentProfileIdProvider), old.id);
        expect(requestedPaths, ['/s/new-token']);
      },
    );

    test(
      'upsert collapses duplicate copies of the same subscription',
      () async {
        final duplicate = Profile.normal(
          label: 'kaisheng',
          url: panelUrl('new-token'),
        );
        final keeper = Profile.normal(
          label: 'kaisheng',
          url: panelUrl('new-token'),
        );
        final zombie = Profile.normal(
          label: 'kaisheng',
          url: panelUrl('old-token'),
        );
        final governance = governanceContainer([
          duplicate,
          keeper,
          zombie,
        ], keeper.id);

        await governance
            .read(profilesActionProvider.notifier)
            .upsertProfileFromLink(panelUrl('new-token'), makeCurrent: true);

        expect(governance.read(profilesProvider).map((profile) => profile.id), [
          keeper.id,
        ]);
        expect(governance.read(currentProfileIdProvider), keeper.id);
      },
    );

    test(
      'addProfileFromLink updates the same URL instead of duplicating',
      () async {
        final existing = Profile.normal(
          label: 'kaisheng',
          url: panelUrl('new-token'),
        );
        final duplicate = Profile.normal(
          label: 'kaisheng',
          url: panelUrl('new-token'),
        );
        final governance = governanceContainer([
          existing,
          duplicate,
        ], existing.id);

        await governance
            .read(profilesActionProvider.notifier)
            .addProfileFromLink(panelUrl('new-token'));

        expect(governance.read(profilesProvider).map((profile) => profile.id), [
          existing.id,
        ]);
        expect(requestedPaths, ['/s/new-token']);
      },
    );

    test(
      'updateProfiles logs a non-current failure, surfaces current',
      () async {
        final keeper = Profile.normal(
          label: 'kaisheng',
          url: panelUrl('new-token'),
        );
        final zombie = Profile.normal(
          label: 'kaisheng',
          url: panelUrl('old-token'),
        );
        final governance = governanceContainer([keeper, zombie], keeper.id);

        // The zombie 403s; as a non-current profile that is only logged.
        await governance.read(profilesActionProvider.notifier).updateProfiles();
        expect(requestedPaths, containsAll(['/s/new-token', '/s/old-token']));

        final badCurrent = Profile.normal(
          label: 'kaisheng',
          url: panelUrl('old-token'),
        );
        final other = Profile.normal(
          label: 'kaisheng',
          url: panelUrl('new-token'),
        );
        final failing = governanceContainer([badCurrent, other], badCurrent.id);
        await expectLater(
          failing.read(profilesActionProvider.notifier).updateProfiles(),
          throwsA(anything),
        );
        // The rest still updated before the current failure surfaced.
        expect(
          failing.read(profilesProvider).getProfile(other.id)?.lastUpdateDate,
          isNotNull,
        );
      },
    );
  });
}
