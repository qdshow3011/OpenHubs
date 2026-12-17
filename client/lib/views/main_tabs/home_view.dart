import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/form/form.dart';
import 'package:shtong/features/quick_connect/auto_connect.dart';
import 'package:shtong/features/quick_connect/logic.dart';
import 'package:shtong/features/quick_connect/node_edit_view.dart';
import 'package:shtong/features/quick_connect/scenario.dart';
import 'package:shtong/features/quick_connect/scene_pick.dart';
import 'package:shtong/features/quick_connect/state.dart';
import 'package:shtong/features/xboard/balance_view.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/models/models.dart';
import 'package:shtong/pages/scan.dart';
import 'package:shtong/providers/providers.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// OpenHubs 联网 page (dual-app plan 3.3): AI-first status and scene
/// page. One compact status bar with the real tunnel state, scene
/// cards that pick a node and connect on tap, the 自动联网 switch,
/// and node operations behind a second-level 节点详情 page. Nothing
/// from the old professional page is removed; it moved one level in.
/// Connectivity results render as one paragraph with规范标点.
String homeConnectivityParagraph(
  List<String> fragments, {
  bool chinese = true,
}) {
  final cleaned = [
    for (final fragment in fragments)
      if (fragment.trim().isNotEmpty)
        fragment.trim().replaceAll(RegExp(r'[。；;，,、]+$'), ''),
  ];
  if (cleaned.isEmpty) return '';
  if (chinese) return '${cleaned.join('；')}。';
  return '${cleaned.join('; ')}.';
}

/// The five scene cards, in display order; AI 应用 is the default.
enum OpenHubsSceneCard { ai, work, smart, global, direct }

/// Which card reads as selected for a routing mode + scene pair.
OpenHubsSceneCard openHubsSelectedCard({
  required Mode mode,
  required OverseasScenario scenario,
}) {
  return switch (mode) {
    Mode.direct => OpenHubsSceneCard.direct,
    Mode.global => OpenHubsSceneCard.global,
    Mode.rule => switch (scenario.canonical) {
      OverseasScenario.ai => OpenHubsSceneCard.ai,
      OverseasScenario.work => OpenHubsSceneCard.work,
      _ => OpenHubsSceneCard.smart,
    },
  };
}

/// One-line status for the bar and the AI-home strip. The tunnel
/// state is the only truth: disconnected never reads as connected,
/// and a hand-picked node always carries its 手工节点 mark.
String openHubsStatusLine({
  required HomeConnectionState connection,
  required Mode mode,
  required String? nodeName,
  required bool manual,
  required bool autoEnabled,
  int? delayMs,
}) {
  return switch (connection) {
    HomeConnectionState.connecting => '正在自动联网…',
    HomeConnectionState.disconnected =>
      autoEnabled ? '未连接' : '未连接 · 自动联网已关',
    HomeConnectionState.connected =>
      mode == Mode.direct
          ? '直连中'
          : [
              manual ? '手工节点' : '已自动联网',
              if (nodeName != null && nodeName.isNotEmpty) nodeName,
              if (delayMs != null && delayMs > 0) '${delayMs}ms',
            ].join(' · '),
  };
}

class HomeView extends ConsumerStatefulWidget {
  const HomeView({super.key});

  @override
  ConsumerState<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends ConsumerState<HomeView> {
  late final ScrollController _scrollController;
  var _testing = false;
  var _testGeneration = 0;
  String? _testStep;
  var _testResults = <({String text, bool ok})>[];

  @override
  void initState() {
    super.initState();
    _scrollController = sheetScrollController(context);
    unawaited(_refreshTodayTraffic());
  }

  Future<void> _refreshTodayTraffic() async {
    final notifier = ref.read(xboardProvider.notifier);
    await notifier.init().catchError((Object _) {});
    if (!mounted || !ref.read(xboardProvider).authed) return;
    await notifier.refreshVpnUsage().catchError((Object _) {});
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _setRunning(bool value) {
    if (value) {
      ref.read(autoConnectProvider.notifier).markManualConnect();
    } else {
      ref.read(autoConnectProvider.notifier).markManualDisconnect();
    }
    if (value) {
      ref.read(scenePickProvider.notifier).syncFocusSelection();
    }
    if (system.isAndroid) {
      ref
          .read(vpnSettingProvider.notifier)
          .update((state) => state.copyWith(enable: value));
      return;
    }
    final lifecycleReports =
        value && ref.read(coreStatusProvider) == CoreStatus.disconnected;
    unawaited(
      ref
          .read(setupActionProvider.notifier)
          .setRunning(value)
          .then<void>(
            (_) {},
            onError: (Object error) {
              if (mounted && !lifecycleReports) {
                dialogs.showBanner(error.toString(), level: BannerLevel.error);
              }
            },
          ),
    );
  }

  /// Stepwise test of the selected node only: connectivity/delay, then
  /// a real overseas domain through it, each result shown as it lands.
  /// The old version delay-tested every proxy in every group behind a
  /// lone ellipsis (minutes, no verdict) and silently disabled the row
  /// when no groups had loaded, so a tap looked like nothing happened.
  Future<void> _connectivityTest(String? nodeName) async {
    if (_testing) return;
    final l10n = context.appLocalizations;
    if (nodeName == null || nodeName.isEmpty) {
      setState(
        () => _testResults = [(text: l10n.homeConnectivityNoNode, ok: false)],
      );
      return;
    }
    final generation = ++_testGeneration;
    bool stale() => generation != _testGeneration || !mounted;
    String failureReason() => ref.read(isStartProvider)
        ? l10n.homeConnectivityReasonTimeout
        : l10n.homeConnectivityReasonNotConnected;
    setState(() {
      _testing = true;
      _testResults = [];
      _testStep = '1/2 ${l10n.homeConnectivityStepNode}';
    });
    // The manual test also measures every node so the list reorders by
    // fresh delay (plan6 item 5); with the connection off that would
    // only stamp timeouts, so it runs only while connected.
    if (ref.read(isStartProvider) &&
        ref.read(coreStatusProvider) == CoreStatus.connected) {
      unawaited(ref.read(proxiesActionProvider.notifier).testAllNodes());
    }
    final probe = ref.read(proxiesActionProvider.notifier).probeProxy;
    final nodeDelay = await probe(
      proxyName: nodeName,
      testUrl: defaultTestUrl,
      timeout: const Duration(seconds: 5),
    );
    if (stale()) return;
    setState(() {
      _testResults = [
        (
          text: nodeDelay == null
              ? l10n.homeConnectivityNodeFail(nodeName, failureReason())
              : l10n.homeConnectivityNodeOk(nodeName, '$nodeDelay'),
          ok: nodeDelay != null,
        ),
      ];
      _testStep = '2/2 ${l10n.homeConnectivityStepOverseas}';
    });
    final overseasDelay = await probe(
      proxyName: nodeName,
      testUrl: 'https://www.google.com',
      timeout: const Duration(seconds: 5),
    );
    if (stale()) return;
    setState(() {
      _testing = false;
      _testStep = null;
      _testResults = [
        ..._testResults,
        (
          text: overseasDelay == null
              ? l10n.homeConnectivityOverseasFail(failureReason())
              : l10n.homeConnectivityOverseasOk('$overseasDelay'),
          ok: overseasDelay != null,
        ),
      ];
    });
  }

  void _cancelConnectivityTest() {
    if (!_testing) return;
    _testGeneration++;
    setState(() {
      _testing = false;
      _testStep = null;
      _testResults = [
        ..._testResults,
        (text: context.appLocalizations.homeConnectivityCancelled, ok: false),
      ];
    });
  }

  /// 路由规则： 智能分流 (rule, domestic direct and overseas proxied),
  /// 全局代理 (global, everything through the selected node) or 直连
  /// (direct, nothing proxied). changeMode writes the persisted patch
  /// config and pushes it to the running core, so a switch applies at
  /// once and survives a restart.

  /// Scene card tap: select the scene and connect in one motion.
  /// A hand-picked node is never replaced behind the user's back:
  /// the scene runs on it, or the failure says why in plain words.
  Future<void> _pickCard(OpenHubsSceneCard card) async {
    final setup = ref.read(setupActionProvider.notifier);
    final scenePick = ref.read(scenePickProvider.notifier);
    final auto = ref.read(autoConnectProvider);
    final mode = ref.read(patchClashConfigProvider).mode;
    switch (card) {
      case OpenHubsSceneCard.direct:
        if (mode != Mode.direct) setup.changeMode(Mode.direct);
        scenePick.syncFocusSelection();
        if (!ref.read(isStartProvider)) _setRunning(true);
      case OpenHubsSceneCard.global:
        if (auto.manual || ref.read(focusedNodeProvider) != null) {
          if (mode != Mode.global) setup.changeMode(Mode.global);
          scenePick.syncFocusSelection();
          if (!ref.read(isStartProvider)) _setRunning(true);
        } else {
          final result = await scenePick.apply(
            ref.read(overseasScenarioProvider).canonical,
          );
          if (result.phase == ScenePickPhase.done) {
            setup.changeMode(Mode.global);
            scenePick.syncFocusSelection();
          }
        }
      case OpenHubsSceneCard.ai ||
          OpenHubsSceneCard.work ||
          OpenHubsSceneCard.smart:
        final scenario = switch (card) {
          OpenHubsSceneCard.ai => OverseasScenario.ai,
          OpenHubsSceneCard.work => OverseasScenario.work,
          _ => OverseasScenario.general,
        };
        if (mode != Mode.rule) setup.changeMode(Mode.rule);
        if (auto.manual) {
          final result = await scenePick.applyManual(
            scenario,
            auto.manualNode!,
          );
          if (result.phase != ScenePickPhase.failed &&
              !ref.read(isStartProvider)) {
            _setRunning(true);
          }
        } else {
          await scenePick.apply(scenario);
        }
    }
  }

  /// 恢复自动联网: drop the manual pin everywhere it is recorded,
  /// then let the auto pick run for the current scene at once.
  Future<void> _restoreAuto() async {
    final scenario = ref.read(overseasScenarioProvider).canonical;
    ref.read(sceneNodeMemoryProvider.notifier).clear(scenario);
    await ref.read(autoConnectProvider.notifier).restoreAuto();
    if (!mounted) return;
    await ref
        .read(scenePickProvider.notifier)
        .apply(scenario, forceAuto: true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final running = ref.watch(isStartProvider);
    final runTime = ref.watch(runTimeProvider);
    final mode = ref.watch(
      patchClashConfigProvider.select((state) => state.mode),
    );
    final groups = ref.watch(groupsProvider);
    final selectedMap = ref.watch(selectedMapProvider);
    final selection = currentSelectionOf(
      mode: mode,
      groups: groups,
      selectedMap: selectedMap,
    );
    final scenario = ref.watch(overseasScenarioProvider).canonical;
    final sceneGroup = scenarioGroupFor(
      groups,
      scenario,
      app: ref.watch(aiAppProvider),
    );
    final sceneNode = sceneGroup?.getCurrentSelectedName(
      selectedMap[sceneGroup.name] ?? '',
    );
    final focused = ref.watch(focusedNodeProvider);
    final focusExists =
        focused != null &&
        groups.any((group) => group.all.any((proxy) => proxy.name == focused));
    final nodeName = focusExists
        ? focused
        : mode == Mode.global
        ? selection?.node
        : (sceneNode == null || sceneNode.isEmpty
              ? selection?.node
              : sceneNode);
    final connection = homeConnectionStateOf(
      isStart: running,
      coreStatus: ref.watch(coreStatusProvider),
    );
    final stopReason = ref.watch(coreStopReasonProvider);
    final auto = ref.watch(autoConnectProvider);
    final scenePick = ref.watch(scenePickProvider);
    final todayBytes = ref.watch(
      xboardProvider.select((state) => state.vpnUsage?.today),
    );
    int? delayMs;
    if (nodeName != null) {
      for (final byName in ref.watch(delayDataSourceProvider).values) {
        delayMs ??= byName[nodeName];
      }
    }
    final statusLine = openHubsStatusLine(
      connection: connection,
      mode: mode,
      nodeName: nodeName,
      manual: auto.manual,
      autoEnabled: auto.enabled,
      delayMs: delayMs,
    );
    final statusSubtitle = [
      if (todayBytes != null)
        '${localizeZh('今日')} ${formatBytes(todayBytes)}',
      if (connection == HomeConnectionState.connected && runTime != null)
        getTimeText(runTime),
      if (connection == HomeConnectionState.disconnected &&
          stopReason != null &&
          stopReason.isNotEmpty)
        stopReason,
      if (scenePick.verifying) l10n.sceneVerifying,
    ].join(' · ');
    final selectedCard = openHubsSelectedCard(mode: mode, scenario: scenario);
    final accountStrip = _accountStrip(context);
    final chinese = Localizations.localeOf(context).languageCode == 'zh';
    return Scaffold(
      title: l10n.appDisplayTitle,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.qrCode,
          tooltip: l10n.qrcode,
          onPressed: () =>
              unawaited(BaseNavigator.push(context, const ScanPage())),
        ),
      ],
      body: FocusTraversalGroup(
        policy: OrderedTraversalPolicy(),
        child: Shortcuts(
          shortcuts: const {
            SingleActivator(LogicalKeyboardKey.arrowDown):
                DirectionalFocusIntent(TraversalDirection.down),
            SingleActivator(LogicalKeyboardKey.arrowUp): DirectionalFocusIntent(
              TraversalDirection.up,
            ),
            SingleActivator(LogicalKeyboardKey.arrowLeft):
                DirectionalFocusIntent(TraversalDirection.left),
            SingleActivator(LogicalKeyboardKey.arrowRight):
                DirectionalFocusIntent(TraversalDirection.right),
            SingleActivator(LogicalKeyboardKey.tab): NextFocusIntent(),
            SingleActivator(LogicalKeyboardKey.tab, shift: true):
                PreviousFocusIntent(),
          },
          child: ListView(
            controller: _scrollController,
            padding: context.listInsets.page().copyWith(
              top: context.sectionsTopPadding,
              bottom: 20 + context.bottomInset,
            ),
            children: [
              HomeFocusBlock(
                order: 1,
                onActivate: () =>
                    _setRunning(connection == HomeConnectionState.disconnected),
                child: ListTextScope(
                  scale: ListTextScale.compact,
                  child: generateSection(
                    items: [
                      ListItem.toggle(
                        leading: const GlyphIcon(AppGlyphs.vpn),
                        title: EmojiText(
                          localizeZh(statusLine),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: statusSubtitle.isEmpty
                            ? null
                            : Text(
                                statusSubtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                        value: connection != HomeConnectionState.disconnected,
                        onChanged: _setRunning,
                      ),
                      if (auto.manual)
                        DecorationListItem(
                          leading: const GlyphIcon(AppGlyphs.pin),
                          title: Text(
                            '${localizeZh('手工节点')} · ${auto.manualNode}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            localizeZh('自动联网已取消，按手工节点运行'),
                          ),
                          trailing: Text(localizeZh('恢复自动联网')),
                          onPressed: () => unawaited(_restoreAuto()),
                        ),
                      if (scenePick.phase == ScenePickPhase.failed &&
                          scenePick.detail != null)
                        DecorationListItem(
                          leading: GlyphIcon(
                            AppGlyphs.warning,
                            color: context.colorScheme.error,
                          ),
                          title: Text(
                            scenePick.detail!,
                            style: AppTextStyle.caption1
                                .of(context)
                                .copyWith(color: context.colorScheme.error),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (accountStrip != null)
                HomeFocusBlock(order: 2, child: accountStrip),
              HomeFocusBlock(
                order: 3,
                child: _sceneCards(context, selectedCard),
              ),
              HomeFocusBlock(
                order: 4,
                child: generateSection(
                  items: [
                    ListItem.toggle(
                      leading: const GlyphIcon(AppGlyphs.bolt),
                      title: Text(localizeZh('自动联网')),
                      subtitle: Text(
                        localizeZh(
                          '选择模型或应用需要 VPN 时，自动选有效节点并连接',
                        ),
                      ),
                      value: auto.enabled,
                      onChanged: (value) => unawaited(
                        ref
                            .read(autoConnectProvider.notifier)
                            .setEnabled(value),
                      ),
                    ),
                    DecorationListItem(
                      leading: const GlyphIcon(AppGlyphs.proxies),
                      title: Text(localizeZh('节点详情')),
                      subtitle: Text(
                        nodeName == null
                            ? localizeZh('搜索、延迟与手工选择')
                            : '${localizeZh('当前')} · $nodeName',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const GlyphIcon(AppGlyphs.chevronForward),
                      onPressed: () => unawaited(
                        BaseNavigator.push(
                          context,
                          const OpenHubsNodeDetailView(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              HomeFocusBlock(
                order: 5,
                child: generateSection(
                  items: [
                    DecorationListItem(
                      leading: const GlyphIcon(AppGlyphs.target),
                      title: Text(l10n.homeConnectivityTest),
                      subtitle: Text(
                        _testing
                            ? homeConnectivityParagraph(
                                ['${l10n.homeConnectivityTesting}：$_testStep'],
                                chinese: chinese,
                              )
                            : l10n.actionDelayTest,
                      ),
                      trailing: _testing
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              spacing: 8,
                              children: [
                                const ActivityIndicator(size: 16),
                                Text(
                                  l10n.homeConnectivityCancel,
                                  style: AppTextStyle.subheadline.of(context),
                                ),
                              ],
                            )
                          : null,
                      onPressed: _testing
                          ? _cancelConnectivityTest
                          : () => unawaited(_connectivityTest(nodeName)),
                    ),
                    if (_testResults.isNotEmpty)
                      DecorationListItem(
                        leading: GlyphIcon(
                          _testResults.every((result) => result.ok)
                              ? AppGlyphs.checkCircle
                              : AppGlyphs.warning,
                          color: _testResults.every((result) => result.ok)
                              ? context.colorScheme.primary
                              : context.colorScheme.error,
                        ),
                        title: Text(
                          homeConnectivityParagraph(
                            [for (final result in _testResults) result.text],
                            chinese: chinese,
                          ),
                          style: AppTextStyle.caption1
                              .of(context)
                              .copyWith(
                                color:
                                    _testResults.every((result) => result.ok)
                                    ? null
                                    : context.colorScheme.error,
                              ),
                        ),
                      ),
                    DecorationListItem(
                      leading: const GlyphIcon(AppGlyphs.rules),
                      title: Text(localizeZh('规则与流量详情')),
                      trailing: const GlyphIcon(AppGlyphs.chevronForward),
                      onPressed: () => ref
                          .read(currentPageLabelProvider.notifier)
                          .toPage(PageLabel.mine),
                    ),
                    if (connection == HomeConnectionState.disconnected)
                      DecorationListItem(
                        leading: const GlyphIcon(AppGlyphs.info),
                        title: Text(
                          localizeZh(
                            '系统同时只能一个隧道：若 BestHubs 正在联网，'
                            '点按开关将由 OpenHubs 接管连接。',
                          ),
                          style: AppTextStyle.caption1.of(context),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sceneCards(BuildContext context, OpenHubsSceneCard selected) {
    final l10n = context.appLocalizations;
    final cards =
        <({OpenHubsSceneCard card, Glyph glyph, String title, String desc})>[
          (
            card: OpenHubsSceneCard.ai,
            glyph: AppGlyphs.sparkle,
            title: l10n.overseasScenarioAi,
            desc: localizeZh('为对话与应用选最稳的节点'),
          ),
          (
            card: OpenHubsSceneCard.work,
            glyph: AppGlyphs.account,
            title: l10n.sceneOfficeSocial,
            desc: localizeZh('办公与社交优先稳定'),
          ),
          (
            card: OpenHubsSceneCard.smart,
            glyph: AppGlyphs.split,
            title: localizeZh('智能分流'),
            desc: localizeZh('国内直连，境外走节点'),
          ),
          (
            card: OpenHubsSceneCard.global,
            glyph: AppGlyphs.connections,
            title: localizeZh('全局代理'),
            desc: localizeZh('全部流量走当前节点'),
          ),
          (
            card: OpenHubsSceneCard.direct,
            glyph: AppGlyphs.wifiOff,
            title: localizeZh('直连'),
            desc: localizeZh('不走节点，直接连接'),
          ),
        ];
    return generateSection(
      title: localizeZh('场景'),
      items: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final cardWidth = (constraints.maxWidth - 12) / 2;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final item in cards)
                    SizedBox(
                      width: cardWidth,
                      child: _SceneCard(
                        glyph: item.glyph,
                        title: item.title,
                        description: item.desc,
                        selected: item.card == selected,
                        onTap: () => unawaited(_pickCard(item.card)),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  /// Only trial / insufficient / banned accounts get a banner row,
  /// with trial remainder and a recharge entry; null when hidden so
  /// no invisible focus stop is left behind.
  Widget? _accountStrip(BuildContext context) {
    final l10n = context.appLocalizations;
    final state = ref.watch(xboardProvider);
    if (!state.authed) return null;
    final status = state.accountStatus;
    if (status == 'active' || status.isEmpty) return null;
    final trial = state.trial;
    final days = state.aiLocked ? trial?.daysLeft() : null;
    final title = switch (status) {
      'trial' => localizeZh('免费试用中 · 试用期仅 VPN，充值后开通 AI'),
      'banned' => l10n.accountStatusBanned,
      _ => l10n.accountStatusInsufficient,
    };
    final subtitle = [
      if (state.balanceCents != null)
        '${l10n.xboardBalance} ${formatCents(state.balanceCents!)}',
      if (state.aiLocked && trial != null && trial.trafficTotalBytes > 0)
        '${localizeZh('试用流量剩余 ')}${formatBytes(trial.remainingBytes)} / ${formatBytes(trial.trafficTotalBytes)}',
      if (days != null) localizeZh('剩余 $days 天'),
    ].join(' · ');
    return generateSection(
      items: [
        DecorationListItem(
          leading: const GlyphIcon(AppGlyphs.warning),
          title: Text(title),
          subtitle: subtitle.isEmpty ? null : Text(subtitle),
          trailing: status == 'banned' ? null : Text(l10n.xboardRecharge),
          onPressed: status == 'banned'
              ? null
              : () => unawaited(
                  BaseNavigator.push(context, const XboardBalanceView()),
                ),
        ),
      ],
    );
  }

}

class _SceneCard extends StatelessWidget {
  const _SceneCard({
    required this.glyph,
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final Glyph glyph;
  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: ShapeDecoration(
          color: selected
              ? colorScheme.primaryContainer
              : colorScheme.surfaceContainerLow,
          shape: AppShape.all(16).copyWith(
            side: BorderSide(
              color: selected
                  ? colorScheme.primary
                  : const Color(0x00000000),
              width: 2,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GlyphIcon(
                  glyph,
                  color: selected ? colorScheme.primary : null,
                ),
                const Spacer(),
                if (selected)
                  GlyphIcon(
                    AppGlyphs.checkCircle,
                    size: 18,
                    color: colorScheme.primary,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: AppTextStyle.headline.of(context),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: AppTextStyle.caption1
                  .of(context)
                  .copyWith(color: colorScheme.onSurfaceVariant),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

/// Second level: the full node list with search, delay order, the
/// selected node pinned, manual badge and restore-auto entry.
class OpenHubsNodeDetailView extends ConsumerStatefulWidget {
  const OpenHubsNodeDetailView({super.key});

  @override
  ConsumerState<OpenHubsNodeDetailView> createState() =>
      _OpenHubsNodeDetailViewState();
}

class _OpenHubsNodeDetailViewState
    extends ConsumerState<OpenHubsNodeDetailView> {
  final _nodeKeys = <String, GlobalKey>{};
  var _nodeQuery = '';
  String? _pinnedNodeName;
  int? _pinnedNodeIndex;
  var _visibleNodeNames = <String>[];

  Future<void> _restoreAuto() async {
    final scenario = ref.read(overseasScenarioProvider).canonical;
    ref.read(sceneNodeMemoryProvider.notifier).clear(scenario);
    await ref.read(autoConnectProvider.notifier).restoreAuto();
    if (!mounted) return;
    await ref
        .read(scenePickProvider.notifier)
        .apply(scenario, forceAuto: true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final mode = ref.watch(
      patchClashConfigProvider.select((state) => state.mode),
    );
    final groups = ref.watch(groupsProvider);
    final selectedMap = ref.watch(selectedMapProvider);
    final selection = currentSelectionOf(
      mode: mode,
      groups: groups,
      selectedMap: selectedMap,
    );
    final auto = ref.watch(autoConnectProvider);
    final running = ref.watch(isStartProvider);
    return Scaffold(
      title: localizeZh('节点详情'),
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [
          generateSection(
            items: [
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.vpn),
                title: Text(
                  auto.manual
                      ? '${localizeZh('手工节点')} · ${auto.manualNode}'
                      : auto.enabled
                      ? localizeZh('自动联网')
                      : localizeZh('自动联网已关'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  '${l10n.homeRoutingRule} · ${mode.label}',
                ),
                trailing: auto.manual
                    ? Text(localizeZh('恢复自动联网'))
                    : null,
                onPressed: auto.manual
                    ? () => unawaited(_restoreAuto())
                    : null,
              ),
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.bolt),
                title: Text(l10n.actionDelayTest),
                subtitle: Text(
                  running
                      ? localizeZh('测全部节点延迟并按延迟重排')
                      : localizeZh('连接后可测全部节点延迟'),
                ),
                onPressed: running
                    ? () => unawaited(
                        ref.read(proxiesActionProvider.notifier).testAllNodes(),
                      )
                    : null,
              ),
            ],
          ),
          _nodeSection(context, selection?.node),
        ],
      ),
    );
  }

  /// All nodes (login grants every node) in one flat list, pure delay
  /// ascending (plan6 item 5), region inside the row, searchable.
  /// Exactly one node carries the check, matching the effective
  /// selection; tapping selects it for the current scene, the info
  /// button opens details.
  Widget _nodeSection(BuildContext context, String? current) {
    final l10n = context.appLocalizations;
    final scenario = ref.watch(overseasScenarioProvider).canonical;
    final xboard = ref.watch(xboardProvider);
    final delayMap = ref.watch(delayDataSourceProvider);
    final catalog = buildNodeCatalog(
      groups: ref.watch(groupsProvider),
      selectedMap: ref.watch(selectedMapProvider),
      panelNodes: xboard.servers,
      delays: {for (final byName in delayMap.values) ...byName},
      marks: ref.watch(proxyMarksProvider),
    );
    // Pure delay order (plan6 item 5) for every unselected node; the
    // selected node is pinned at the position it held when selected
    // (方案九第1项), so a connectivity test or node sync reorders the
    // rest around it without moving it.
    var nodes = sortHomeNodes([
      for (final node in catalog)
        if (node.inSubscription) node,
    ]);
    final memory = ref.watch(sceneNodeMemoryProvider).of(scenario);
    final focused = ref.watch(focusedNodeProvider);
    final checked = effectiveSelectedNodeName(
      nodes,
      preferred: focused ?? memory?.nodeName ?? current,
    );
    if (checked != _pinnedNodeName) {
      _pinnedNodeName = checked;
      _pinnedNodeIndex = checked == null
          ? null
          : nodes.indexWhere((node) => node.name == checked);
      if (_pinnedNodeIndex != null && _pinnedNodeIndex! < 0) {
        _pinnedNodeIndex = null;
      }
    }
    nodes = pinSelectedHomeNode(
      nodes,
      selectedName: _pinnedNodeName,
      pinnedIndex: _pinnedNodeIndex,
    );
    final query = _nodeQuery.trim();
    if (query.isNotEmpty) nodes = filterCatalog(nodes, query);
    _visibleNodeNames = [for (final node in nodes.take(120)) node.name];
    return generateSection(
      title: l10n.homeAllNodes,
      items: [
        FormRow(
          title: l10n.search,
          trailing: FormRowTextField(
            hintText: localizeZh('名称 / 地区'),
            autocorrect: false,
            onChanged: (value) => setState(() => _nodeQuery = value),
          ),
        ),
        if (nodes.isEmpty) DecorationListItem(title: Text(l10n.homeNoNodes)),
        for (final node in nodes.take(120))
          _nodeRow(
            context,
            scenario: scenario,
            node: node,
            checked: node.name == checked,
            manual: memory?.manual == true && memory?.nodeName == node.name,
            trial: xboard.aiLocked,
          ),
      ],
    );
  }

  Widget _nodeRow(
    BuildContext context, {
    required OverseasScenario scenario,
    required CatalogNode node,
    required bool checked,
    required bool manual,
    required bool trial,
  }) {
    final l10n = context.appLocalizations;
    final rate = node.rate ?? 1;
    final locked = trial && rate > 1;
    final delay = node.delayMs;
    final edited = ref.watch(
      nodeOverridesProvider.select((state) => state.containsKey(node.name)),
    );
    return DecorationListItem(
      key: _nodeKeys.putIfAbsent(node.name, GlobalKey.new),
      isSelected: checked,
      horizontalTitleGap: 10,
      minVerticalPadding: 6,
      minHeight: 48,
      leading: _regionBadge(context, node, checked),
      title: EmojiText(
        node.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        // 方案 1.3：节点行文字缩小一号，点击区域不变。
        style: AppTextStyle.custom(
          context,
          size: 14,
          leading: 19,
        ).copyWith(color: context.colorScheme.onSurface),
      ),
      subtitle: Text(
        [
          if (node.region.isNotEmpty) node.regionLabel,
          if (node.type.isNotEmpty) node.type.toUpperCase(),
          '${formatProxyRate(rate)} ${localizeZh('倍率')}',
          if (node.online == true) localizeZh('在线'),
          if (manual) localizeZh('已手动指定'),
          if (edited) localizeZh('已本地编辑'),
          if (locked) localizeZh('充值后可用'),
        ].join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyle.custom(
          context,
          size: 11,
          leading: 15,
        ).copyWith(color: context.colorScheme.onSurfaceVariant),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            delay == null
                ? ''
                : delay > 0
                ? '$delay ms'
                : l10n.delayFailed,
            style: AppTextStyle.custom(
              context,
              size: 11,
              leading: 15,
            ).copyWith(color: context.colorScheme.delayColor(delay)),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            // 方案八第7项： ⓘ opens the node edit page.
            onTap: () => unawaited(
              BaseNavigator.push(
                context,
                NodeEditView(nodeName: node.name, nodeType: node.type),
              ),
            ),
            child: const GlyphIcon(AppGlyphs.info),
          ),
        ],
      ),
      onPressed: locked
          ? () => unawaited(
              BaseNavigator.push(context, const XboardBalanceView()),
            )
          : () {
              // 方案十二第6项： hand-picking a node cancels auto
              // selection; everything runs on this node until the
              // user restores 自动联网.
              ref.read(autoConnectProvider.notifier).markManual(node.name);
              unawaited(
                ref
                    .read(scenePickProvider.notifier)
                    .applyManual(scenario, node.name),
              );
            },
    );
  }

  /// Circular region badge sized to the two text lines beside it
  /// (subheadline 20 dp + caption1 16 dp), Shadowrocket-style; the
  /// checked node keeps its check as a corner badge on the circle.
  Widget _regionBadge(BuildContext context, CatalogNode node, bool checked) {
    final colorScheme = context.colorScheme;
    final code = regionCodeOfNode(node);
    return SizedBox(
      width: 36,
      height: 36,
      child: Stack(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              color: colorScheme.secondaryContainer,
              shape: AppShape.full.copyWith(
                side: BorderSide(
                  color: checked
                      ? colorScheme.primary
                      : const Color(0x00000000),
                  width: 2,
                ),
              ),
            ),
            child: code == null
                ? GlyphIcon(
                    AppGlyphs.proxies,
                    size: 18,
                    color: colorScheme.onSecondaryContainer,
                  )
                : Text(
                    code,
                    style: AppTextStyle.custom(
                      context,
                      size: 10,
                      leading: 12,
                      weight: FontWeight.w600,
                    ).copyWith(color: colorScheme.onSecondaryContainer),
                  ),
          ),
          if (checked)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 14,
                height: 14,
                alignment: Alignment.center,
                decoration: ShapeDecoration(
                  color: colorScheme.primary,
                  shape: AppShape.full,
                ),
                child: GlyphIcon(
                  AppGlyphs.check,
                  size: 9,
                  color: colorScheme.onPrimary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Thin status strip on the AI home page: same truth as the 联网
/// status bar, one tap straight to the 联网 page.
class OpenHubsNetStatusStrip extends ConsumerWidget {
  const OpenHubsNetStatusStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(
      patchClashConfigProvider.select((state) => state.mode),
    );
    final connection = homeConnectionStateOf(
      isStart: ref.watch(isStartProvider),
      coreStatus: ref.watch(coreStatusProvider),
    );
    final auto = ref.watch(autoConnectProvider);
    final nodeName = ref.watch(focusedNodeProvider) ?? auto.nodeName;
    final text = switch (connection) {
      HomeConnectionState.connected =>
        mode == Mode.direct
            ? localizeZh('直连中')
            : '${localizeZh('已联网')}${nodeName == null ? '' : ' · $nodeName'}',
      HomeConnectionState.connecting => localizeZh('正在自动联网…'),
      HomeConnectionState.disconnected =>
        auto.enabled
            ? localizeZh('未联网，需要时自动连接')
            : localizeZh('未联网 · 自动联网已关'),
    };
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () =>
          ref.read(currentPageLabelProvider.notifier).toPage(PageLabel.dashboard),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(
          children: [
            GlyphIcon(
              connection == HomeConnectionState.connected
                  ? AppGlyphs.checkCircle
                  : AppGlyphs.vpn,
              size: 14,
              color: connection == HomeConnectionState.connected
                  ? context.colorScheme.primary
                  : context.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: EmojiText(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyle.caption1
                    .of(context)
                    .copyWith(color: context.colorScheme.onSurfaceVariant),
              ),
            ),
            const GlyphIcon(AppGlyphs.chevronForward, size: 14),
          ],
        ),
      ),
    );
  }
}

/// One focusable home block: touch, keyboard arrows/Tab and TV remote
/// all land here in visual order, the focused block is ringed, and
/// Enter / remote select / Space runs [onActivate]. Inner controls
/// stay reachable as the next stops after the block itself, so no
/// home area is a focus dead zone.
class HomeFocusBlock extends StatefulWidget {
  const HomeFocusBlock({
    super.key,
    required this.order,
    required this.child,
    this.onActivate,
  });

  final double order;
  final Widget child;
  final VoidCallback? onActivate;

  @override
  State<HomeFocusBlock> createState() => _HomeFocusBlockState();
}

class _HomeFocusBlockState extends State<HomeFocusBlock> {
  var _focused = false;

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || widget.onActivate == null) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.gameButtonA) {
      widget.onActivate!();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return FocusTraversalOrder(
      order: NumericFocusOrder(widget.order),
      child: Focus(
        onFocusChange: (value) => setState(() => _focused = value),
        onKeyEvent: _onKey,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: ShapeDecoration(
            shape: AppShape.all(16).copyWith(
              side: BorderSide(
                color: _focused
                    ? context.colorScheme.primary
                    : const Color(0x00000000),
                width: 2,
              ),
            ),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}
