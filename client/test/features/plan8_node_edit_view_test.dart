import 'dart:io';

import 'package:shtong/common/common.dart';
import 'package:shtong/features/form/form.dart';
import 'package:shtong/features/quick_connect/node_edit_view.dart';
import 'package:shtong/features/quick_connect/node_override.dart';
import 'package:shtong/features/quick_connect/state.dart';
import 'package:shtong/models/models.dart';
import 'package:shtong/providers/providers.dart';
import 'package:shtong/state.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_paths.dart';
import '../helpers/preferences.dart';
import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

class _RecordingSetup extends SetupAction {
  final appliedForces = <bool>[];

  @override
  void build() {}

  @override
  Future<bool> applyProfile({
    bool silence = false,
    bool force = false,
    Future<void> Function()? preloadInvoke,
  }) async {
    appliedForces.add(force);
    return true;
  }
}

const _validOverride = <String, Object?>{
  'type': 'vless',
  'server': 'edited.example.com',
  'port': 8443,
  'uuid': 'edited-uuid',
  'network': 'ws',
  'flow': 'xtls-rprx-vision',
  'tls': true,
  'smux': {'enabled': true},
  'plugin': 'obfs',
  'tfo': true,
  'udp': true,
  'dialer-proxy': 'Relay',
  nodeRemarkKey: 'old note',
};

void main() {
  late Directory root;
  late _RecordingSetup setup;
  late ProviderContainer container;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('node_edit_view_test');
    await useAppPaths(root);
    setup = _RecordingSetup();
  });

  tearDown(() async {
    container.dispose();
    if (root.existsSync()) await root.delete(recursive: true);
  });

  Future<void> pumpEditor(
    WidgetTester tester, {
    Map<String, Object> preferences = const {},
    List<Profile> profiles = const [],
    int? profileId,
    bool running = false,
    String nodeType = 'vless',
  }) async {
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await mockPreferences(preferences);
    container = ProviderContainer(
      overrides: [
        profilesProvider.overrideWith(() => TestProfiles(profiles)),
        currentProfileIdProvider.overrideWithBuild((_, _) => profileId),
        setupActionProvider.overrideWith(() => setup),
        runTimeProvider.overrideWithBuild((_, _) => running ? 60 : null),
      ],
    );
    globalState.container = container;
    await tester.runAsync(
      () => container.read(focusedNodeProvider.notifier).ensureLoaded(),
    );
    container
        .read(viewSizeProvider.notifier)
        .update((_) => const Size(900, 2600));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TestApp(
          child: Builder(
            builder: (context) => FilledButton(
              onPressed: () => Navigator.of(context).push(
                HostPageRoute<void>(
                  builder: (_) =>
                      NodeEditView(nodeName: 'US 01', nodeType: nodeType),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    for (var attempt = 0; attempt < 100; attempt++) {
      await tester.pump(const Duration(milliseconds: 50));
      final scaffolds = find.byType(Scaffold);
      if (scaffolds.evaluate().isNotEmpty &&
          !tester.widget<Scaffold>(scaffolds.first).isLoading) {
        break;
      }
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    await tester.pump();
    expect(find.byType(NodeEditView), findsOneWidget);
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold).first).isLoading,
      isFalse,
    );
  }

  Finder row(String title) =>
      find.ancestor(of: find.text(title), matching: find.byType(FormRow));

  Finder field(String title) =>
      find.descendant(of: row(title), matching: find.byType(EditableText));

  String fieldText(WidgetTester tester, String title) =>
      tester.widget<EditableText>(field(title)).controller.text;

  Finder toggle(String title) => find.descendant(
    of: find.ancestor(of: find.text(title), matching: find.byType(ListItem)),
    matching: find.byType(Switch),
  );

  Future<void> tapSave(WidgetTester tester) async {
    await tester.tap(find.text('保存'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> settleBanners(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets(
    'loads the subscription node merged with its override, edits every '
    'field, and saves the override while disconnected',
    (tester) async {
      final profilesDir = Directory('${root.path}/profiles')
        ..createSync(recursive: true);
      File('${profilesDir.path}/1.yaml').writeAsStringSync('''
proxies:
  - name: CH 01
    type: ss
    server: ch.example.com
    port: 8388
    password: ch-password
  - name: US 01
    type: vless
    server: sub.example.com
    port: 443
    uuid: sub-uuid
    network: tcp
    tls: false
    udp: false
''');
      await pumpEditor(
        tester,
        preferences: {
          'nodeOverrides': encodeNodeOverrides({'US 01': _validOverride}),
        },
        profiles: [const Profile(id: 1, autoUpdateDuration: Duration.zero)],
        profileId: 1,
      );

      expect(find.text('编辑节点'), findsOneWidget);
      expect(find.textContaining('此节点已有本地编辑'), findsOneWidget);
      expect(fieldText(tester, '类型'), 'vless');
      expect(fieldText(tester, '地址'), 'edited.example.com');
      expect(fieldText(tester, '端口'), '8443');
      expect(fieldText(tester, '密码'), 'edited-uuid');
      expect(fieldText(tester, '传输方式'), 'ws');
      expect(fieldText(tester, '流控'), 'xtls-rprx-vision');
      expect(fieldText(tester, '插件'), 'obfs');
      expect(fieldText(tester, '代理通过'), 'Relay');
      expect(fieldText(tester, '备注'), 'old note');
      for (final title in ['TLS', '多路复用', 'TCP 快速打开', 'UDP 转发']) {
        expect(
          tester.widget<Switch>(toggle(title)).value,
          isTrue,
          reason: title,
        );
      }
      expect(find.text('恢复订阅配置'), findsOneWidget);

      expect(tester.widget<EditableText>(field('密码')).obscureText, isTrue);
      await tester.tap(find.byTooltip(currentAppLocalizations.showPassword));
      await tester.pump();
      expect(tester.widget<EditableText>(field('密码')).obscureText, isFalse);
      await tester.tap(find.byTooltip(currentAppLocalizations.hidePassword));
      await tester.pump();
      expect(tester.widget<EditableText>(field('密码')).obscureText, isTrue);

      await tester.enterText(field('地址'), 'new.example.com');
      await tester.enterText(field('端口'), '9443');
      await tester.enterText(field('密码'), 'new-uuid');
      await tester.enterText(field('传输方式'), 'grpc');
      await tester.enterText(field('流控'), '');
      await tester.enterText(field('插件'), '');
      await tester.enterText(field('代理通过'), 'Backup');
      await tester.enterText(field('备注'), 'fresh note');
      await tester.tap(toggle('TLS'));
      await tester.tap(toggle('多路复用'));
      await tester.pump();
      expect(tester.widget<Switch>(toggle('TLS')).value, isFalse);
      expect(tester.widget<Switch>(toggle('多路复用')).value, isFalse);

      await tapSave(tester);

      expect(find.byType(NodeEditView), findsNothing);
      expect(setup.appliedForces, isEmpty);
      final saved = container.read(nodeOverridesProvider)['US 01'];
      expect(saved, {
        'type': 'vless',
        'server': 'new.example.com',
        'port': 9443,
        'uuid': 'new-uuid',
        'network': 'grpc',
        'flow': null,
        'tls': false,
        'smux': {'enabled': false},
        'plugin': null,
        'tfo': true,
        'udp': true,
        'dialer-proxy': 'Backup',
        nodeRemarkKey: 'fresh note',
      });
      expect(
        decodeNodeOverrides(await Preferences().getNodeOverrides()),
        container.read(nodeOverridesProvider),
      );
      await settleBanners(tester);
    },
  );

  testWidgets('validation keeps the page open until every field is valid', (
    tester,
  ) async {
    await pumpEditor(tester, nodeType: 'ss');

    expect(find.textContaining('订阅节点可编辑'), findsOneWidget);
    expect(find.text('恢复订阅配置'), findsNothing);
    expect(fieldText(tester, '类型'), 'ss');

    await tapSave(tester);
    expect(find.byType(NodeEditView), findsOneWidget);
    expect(container.read(nodeOverridesProvider), isEmpty);

    await tester.enterText(field('地址'), 'h.example.com');
    await tapSave(tester);
    expect(find.byType(NodeEditView), findsOneWidget);

    await tester.enterText(field('端口'), '70000');
    await tapSave(tester);
    expect(find.byType(NodeEditView), findsOneWidget);

    await tester.enterText(field('端口'), '8388');
    await tapSave(tester);
    expect(find.byType(NodeEditView), findsOneWidget);
    expect(container.read(nodeOverridesProvider), isEmpty);

    await tester.enterText(field('密码'), 'secret');
    await tester.enterText(field('类型'), '');
    await tapSave(tester);
    expect(find.byType(NodeEditView), findsOneWidget);
    expect(container.read(nodeOverridesProvider), isEmpty);

    await tester.enterText(field('类型'), 'ss');
    await tapSave(tester);
    expect(find.byType(NodeEditView), findsNothing);
    final saved = container.read(nodeOverridesProvider)['US 01']!;
    expect(saved['type'], 'ss');
    expect(saved['server'], 'h.example.com');
    expect(saved['port'], 8388);
    expect(saved.values, contains('secret'));
    await settleBanners(tester);
  });

  testWidgets('saving another node while running re-applies without a prompt, '
      'even when the profile file is unreadable', (tester) async {
    await pumpEditor(
      tester,
      preferences: {
        'focusedNode': 'CH 01',
        'nodeOverrides': encodeNodeOverrides({'US 01': _validOverride}),
      },
      profiles: [const Profile(id: 7, autoUpdateDuration: Duration.zero)],
      profileId: 7,
      running: true,
    );
    expect(fieldText(tester, '地址'), 'edited.example.com');

    await tester.enterText(field('地址'), 'moved.example.com');
    await tapSave(tester);

    expect(find.text('立即重连'), findsNothing);
    expect(find.byType(NodeEditView), findsNothing);
    expect(setup.appliedForces, [true]);
    expect(
      container.read(nodeOverridesProvider)['US 01']?['server'],
      'moved.example.com',
    );
    await settleBanners(tester);
  });

  testWidgets('saving the focused node while running can reconnect now', (
    tester,
  ) async {
    await pumpEditor(
      tester,
      preferences: {
        'focusedNode': 'US 01',
        'nodeOverrides': encodeNodeOverrides({'US 01': _validOverride}),
      },
      running: true,
    );

    await tester.enterText(field('备注'), 'reconnect note');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(find.text('编辑当前节点'), findsOneWidget);
    expect(find.textContaining('重新连接后新配置生效'), findsOneWidget);
    await tester.tap(find.text('立即重连'));
    await tester.pumpAndSettle();

    expect(find.byType(NodeEditView), findsNothing);
    expect(setup.appliedForces, [true]);
    expect(
      container.read(nodeOverridesProvider)['US 01']?[nodeRemarkKey],
      'reconnect note',
    );
    await settleBanners(tester);
  });

  testWidgets('saving the focused node while running can reconnect later', (
    tester,
  ) async {
    await pumpEditor(
      tester,
      preferences: {
        'focusedNode': 'US 01',
        'nodeOverrides': encodeNodeOverrides({'US 01': _validOverride}),
      },
      running: true,
    );

    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(find.text('稍后'), findsOneWidget);
    await tester.tap(find.text('稍后'));
    await tester.pumpAndSettle();

    expect(find.byType(NodeEditView), findsNothing);
    expect(setup.appliedForces, isEmpty);
    expect(container.read(nodeOverridesProvider), contains('US 01'));
    await settleBanners(tester);
  });

  testWidgets('restoring the subscription clears the override and re-applies', (
    tester,
  ) async {
    await pumpEditor(
      tester,
      preferences: {
        'nodeOverrides': encodeNodeOverrides({'US 01': _validOverride}),
      },
      running: true,
    );

    await tester.ensureVisible(find.text('恢复订阅配置'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('恢复订阅配置'));
    await tester.pumpAndSettle();

    expect(find.byType(NodeEditView), findsNothing);
    expect(container.read(nodeOverridesProvider), isEmpty);
    expect(setup.appliedForces, [true]);
    expect(
      decodeNodeOverrides(await Preferences().getNodeOverrides()),
      isEmpty,
    );
    await settleBanners(tester);
  });
}
