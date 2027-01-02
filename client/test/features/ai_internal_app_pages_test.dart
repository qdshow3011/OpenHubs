import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shtong/features/xboard/ai_app_store_view.dart';
import 'package:shtong/features/xboard/ai_composer_bar.dart';
import 'package:shtong/features/xboard/ai_internal_apps.dart';
import 'package:shtong/features/xboard/ai_internal_apps_view.dart';
import 'package:shtong/features/xboard/ai_settings_view.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/state.dart';

import '../helpers/preferences.dart';
import '../helpers/test_app.dart';

class _FakeXboard extends Xboard {
  @override
  XboardState build() => const XboardState(authed: true, initialized: true);

  @override
  Future<void> init() async {}

  @override
  Future<void> refreshAiOverview() async {}
}

void main() {
  const overview = XboardAiOverview(
    models: [
      XboardAiModel(id: 'top-1', name: 'Top One', category: 'top'),
      XboardAiModel(id: 'free-1', name: 'Free One', category: 'free'),
    ],
  );

  Future<void> pumpPage(
    WidgetTester tester,
    XboardAiInternalApp app, {
    bool trialLocked = false,
  }) async {
    await mockPreferences();
    tester.view.physicalSize = const Size(1200, 4800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var closed = false;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [xboardProvider.overrideWith(() => _FakeXboard())],
        child: TestApp(
          locale: const Locale('zh'),
          child: aiInternalAppPage(
            app: app,
            overview: overview,
            onClose: () => closed = true,
            onBackToAi: () {},
            trialLocked: trialLocked,
            balanceCents: 8666,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(closed, isFalse);
  }

  for (final app in aiMergeInternalApps(const [])) {
    testWidgets('${app.key} page renders its ground and input', (tester) async {
      await pumpPage(tester, app);
      expect(tester.takeException(), isNull);
      expect(
        find.textContaining(app.placeholder).evaluate().isNotEmpty ||
            find.byType(EditableText).evaluate().isNotEmpty,
        isTrue,
      );
      final fields = find.byType(EditableText);
      if (fields.evaluate().isNotEmpty) {
        await tester.enterText(fields.first, '测试输入');
        await tester.pump();
      }
      // Tap option chips (ratio/count/language/plan days) where present.
      for (final label in const [
        '3:4',
        '16:9',
        '2',
        '4',
        '英文',
        '中文',
        '7 天',
        '14 天',
        '30 天',
      ]) {
        final chip = find.text(label);
        if (chip.evaluate().isNotEmpty) {
          await tester.ensureVisible(chip.first);
          await tester.tap(chip.first, warnIfMissed: false);
          await tester.pump();
        }
      }
      // Tap through the page's own controls (tabs, chips, toggles).
      // ppt/data open the file picker; skip their controls.
      final tapCount = (app.key == 'ppt' || app.key == 'data') ? 0 : 12;
      for (var i = 0; i < tapCount; i++) {
        final detectors = find.byType(GestureDetector);
        if (i >= detectors.evaluate().length) break;
        await tester.ensureVisible(detectors.at(i));
        await tester.pump();
        await tester.tap(detectors.at(i), warnIfMissed: false);
        await tester.pump();
        // Dismiss any sheet/dialog a control opened.
        await tester.tapAt(const Offset(10, 10));
        await tester.pump();
      }
      // Scroll the page body so below-the-fold sections build too.
      final scrollables = find.byType(Scrollable);
      if (scrollables.evaluate().isNotEmpty) {
        await tester.drag(scrollables.first, const Offset(0, -600));
        await tester.pump();
        await tester.drag(scrollables.first, const Offset(0, 600));
        await tester.pump();
      }
    });
  }

  testWidgets('tap outside input hides keyboard, boxes match capsule', (
    tester,
  ) async {
    final app = aiMergeInternalApps(
      const [],
    ).firstWhere((app) => app.key == 'translate');
    await pumpPage(tester, app);
    final field = find.byType(EditableText).first;
    final focusNode = tester.widget<EditableText>(field).focusNode;
    await tester.tap(field);
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);
    // 点输入框内不收键盘。
    await tester.tap(field);
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);
    // 点输入框与键盘外任意处（页面空白区）立即收起。
    await tester.tapAt(const Offset(600, 2400));
    await tester.pump();
    expect(focusNode.hasFocus, isFalse);
    // 语言文字框底色与底部输入胶囊底色一致。
    final context = tester.element(field);
    final boxColors = [
      for (final container in tester.widgetList<Container>(
        find.byType(Container),
      ))
        if (container.decoration is ShapeDecoration)
          (container.decoration! as ShapeDecoration).color,
    ];
    expect(boxColors, contains(AiComposerStyle.fillColor(context)));
  });

  testWidgets('trial locked page still renders', (tester) async {
    await pumpPage(
      tester,
      aiMergeInternalApps(const []).first,
      trialLocked: true,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('unknown app key renders nothing', (tester) async {
    await pumpPage(
      tester,
      const XboardAiInternalApp(key: 'external', name: '外部应用'),
    );
    expect(find.text('外部应用'), findsNothing);
  });

  testWidgets('AI应用加速器 renders sections and opens one', (tester) async {
    await mockPreferences();
    tester.view.physicalSize = const Size(1200, 4800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer(
      overrides: [xboardProvider.overrideWith(() => _FakeXboard())],
    );
    addTearDown(container.dispose);
    globalState.container = container;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TestApp(
          locale: const Locale('zh'),
          child: AiAppStoreView(onClose: () {}, overview: overview),
        ),
      ),
    );
    await tester.pump();
    // 完善方案3第2/3项：标题AI应用加速器、邀请提示、无搜索无精选.
    expect(find.text('AI应用加速器'), findsWidgets);
    expect(find.text('（邀请好友注册，双方各得7天+10GB）'), findsWidgets);
    expect(find.text('搜索应用'), findsNothing);
    expect(find.text('精选推荐'), findsNothing);
    expect(find.text('热门应用'), findsWidgets);
    expect(find.text('为你推荐'), findsNothing);
    await tester.drag(find.byType(ListView).first, const Offset(0, -4000));
    await tester.pump();
    expect(find.text('工作学习'), findsWidgets);
    expect(find.text('联网搜索'), findsNothing);
    expect(find.text('雅思星图背单词'), findsNothing);
    expect(find.text('图像生成'), findsWidgets);
    expect(find.text('写作助手'), findsWidgets);
    await tester.tap(find.text('翻译助手').first, warnIfMissed: false);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('windows layout: brand bar, status area, grid, ranking', (
    tester,
  ) async {
    await mockPreferences();
    AiAppStoreView.windowsLayoutOverride = true;
    addTearDown(() => AiAppStoreView.windowsLayoutOverride = null);
    tester.view.physicalSize = const Size(1600, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer(
      overrides: [xboardProvider.overrideWith(() => _FakeXboard())],
    );
    addTearDown(container.dispose);
    globalState.container = container;
    var closed = false;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TestApp(
          locale: const Locale('zh'),
          child: SizedBox(
            height: 1200,
            child: AiAppStoreView(
              onClose: () => closed = true,
              overview: overview,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    // 电脑管家截图式样：左图标导航/中间大标题网格/右侧分类卡，中间无分类.
    expect(find.text('OpenHubs'), findsWidgets);
    expect(find.text('首页货架'), findsOneWidget);
    expect(find.text('应用分类'), findsOneWidget);
    expect(find.text('全部应用'), findsOneWidget);
    expect(find.text('账户状态'), findsOneWidget);
    expect(find.text('热门排行榜'), findsOneWidget);
    expect(find.text('账户余额'), findsOneWidget);
    expect(find.text('邀请好友'), findsOneWidget);
    expect(find.text('AI应用加速器'), findsWidgets);
    // 功能导航与分类筛选可点.
    await tester.tap(find.text('热门应用').first);
    await tester.pump();
    await tester.tap(find.text('首页货架'));
    await tester.pump();
    final category = find.text('工作学习');
    if (category.evaluate().isNotEmpty) {
      await tester.tap(category.first, warnIfMissed: false);
      await tester.pump();
      await tester.tap(find.text('全部应用').first, warnIfMissed: false);
      await tester.pump();
    }
    // 状态大按钮 AI对话 -> onClose 切对话.
    await tester.tap(find.text('AI对话').first);
    await tester.pump();
    expect(closed, isTrue);
    expect(tester.takeException(), isNull);
  });

  for (final mode in AiSettingsMode.values) {
    testWidgets('ai settings $mode renders groups', (tester) async {
      await mockPreferences();
      tester.view.physicalSize = const Size(1200, 4800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final container = ProviderContainer(
        overrides: [xboardProvider.overrideWith(() => _FakeXboard())],
      );
      addTearDown(container.dispose);
      globalState.container = container;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TestApp(
            locale: const Locale('zh'),
            child: AiSettingsView(
              mode: mode,
              overview: overview,
              onClose: () {},
              onPickModel: (_) {},
              currentAssistantId: null,
              onUseAssistant: (_) {},
              webSearch: false,
              imageGen: false,
              onToolsChanged: ({webSearch, imageGen}) {},
              temporary: false,
              onTemporaryChanged: (_) {},
              density: 'comfortable',
              codeTheme: 'auto',
              onAppearanceChanged: ({density, codeTheme}) {},
              onExportHistory: () => '{}',
              onImportHistory: (_) => 0,
              onClearHistory: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      final scrollables = find.byType(Scrollable);
      if (scrollables.evaluate().isNotEmpty) {
        await tester.drag(scrollables.first, const Offset(0, -800));
        await tester.pump();
      }
    });
  }

  test('app glyph and color map every key with a fallback', () {
    for (final icon in const [
      'photos',
      'photo',
      'image',
      'search',
      'language',
      'translate',
      'sparkle',
      'learn',
      'book',
      'layers',
      'ppt',
      'slides',
      'data',
      'chart',
      'devices',
      'desktop',
      'skydive',
      'unknown',
      '',
    ]) {
      expect(aiInternalAppGlyph(icon), isNotNull);
    }
    for (final app in aiMergeInternalApps(const [])) {
      expect(aiInternalAppColor(app.key), isA<Color>());
    }
    expect(aiInternalAppColor('unknown'), isA<Color>());
  });

  test('result image helpers handle data uri and junk', () {
    final png = base64Encode([137, 80, 78, 71]);
    expect(aiImageBytes('data:image/png;base64,$png'), [137, 80, 78, 71]);
    expect(aiImageBytes('https://example.com/a.png'), isNull);
    expect(aiImageBytes('data:image/png;base64,!!!'), isNull);
    expect(aiResultImage('data:image/png;base64,$png'), isA<Image>());
    expect(aiResultImage('https://example.com/a.png'), isA<Image>());
  });
}
