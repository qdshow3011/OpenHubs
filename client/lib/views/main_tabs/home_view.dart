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
import 'package:shtong/views/dashboard/widgets/scene_pick.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 联网 page (Shadowrocket-style): one top card with node connect, routing
/// rule, scene pick and connectivity test, then every node in one flat
/// list (no region grouping or folding), exactly one checked. The
/// routing rule （智能分流 / 全局代理 / 直连） is the core mode itself,
/// independent of the scene; blocks are focusable in visual order.
/// 方案十一 1.7: connectivity results render as one paragraph —
/// fragments joined with规范标点 (full-width for Chinese, half-width
/// inside English/numbers), one final full stop, no doubled marks.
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

class HomeView extends ConsumerStatefulWidget {
  const HomeView({super.key});

  @override
  ConsumerState<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends ConsumerState<HomeView> {
  late final ScrollController _scrollController;
  final _nodeKeys = <String, GlobalKey>{};
  var _nodeQuery = '';
  var _testing = false;
  var _testGeneration = 0;
  String? _testStep;
  var _testResults = <({String text, bool ok})>[];

  /// 方案九第1项： the selected node's pinned list position, captured
  /// when the selection lands on it and held across delay re-sorts
  /// (connectivity test, 10-minute node sync) until another node is
  /// selected.
  String? _pinnedNodeName;
  int? _pinnedNodeIndex;

  @override
  void initState() {
    super.initState();
    _scrollController = sheetScrollController(context);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// 方案八第6项： when the focus jumps (scene/routing auto pick or a
  /// manual tap elsewhere), scroll the node list to it and let the
  /// checked row show where it landed.
  void _scrollToNode(String name) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final keyContext = _nodeKeys[name]?.currentContext;
      if (keyContext != null) {
        unawaited(
          Scrollable.ensureVisible(
            keyContext,
            alignment: 0.35,
            duration: const Duration(milliseconds: 300),
          ),
        );
        return;
      }
      // The row is beyond the built window: jump near it by index,
      // then ensureVisible once it exists.
      final index = _visibleNodeNames.indexOf(name);
      if (index < 0 || !_scrollController.hasClients) return;
      final target = (index * 57.0).clamp(
        0.0,
        _scrollController.position.maxScrollExtent,
      );
      _scrollController.jumpTo(target);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final retryContext = _nodeKeys[name]?.currentContext;
        if (retryContext != null) {
          unawaited(
            Scrollable.ensureVisible(
              retryContext,
              alignment: 0.35,
              duration: const Duration(milliseconds: 300),
            ),
          );
        }
      });
    });
  }

  var _visibleNodeNames = <String>[];

  void _setRunning(bool value) {
    // 方案十二第6项： a manual disconnect is never auto-reconnected;
    // a manual connect clears that suppression.
    if (value) {
      ref.read(autoConnectProvider.notifier).markManualConnect();
    } else {
      ref.read(autoConnectProvider.notifier).markManualDisconnect();
    }
    if (value) {
      // 方案八第4项： starting reads the focused node.
      ref.read(scenePickProvider.notifier).syncFocusSelection();
    }
    if (system.isAndroid) {
      ref
          .read(vpnSettingProvider.notifier)
          .update((state) => state.copyWith(enable: value));
      return;
    }
    // The restart lifecycle already banners its own failure.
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
  void _openRoutingRule(Mode current) {
    unawaited(
      showNestedSheet<void>(
        context,
        builder: (sheetContext) => ListView(
          shrinkWrap: true,
          padding: context.listInsets.page().copyWith(top: 12, bottom: 20),
          children: [
            generateSection(
              title: context.appLocalizations.homeRoutingRule,
              items: [
                for (final mode in Mode.values)
                  DecorationListItem(
                    leading: GlyphIcon(
                      mode == current ? AppGlyphs.checkCircle : AppGlyphs.rules,
                      color: mode == current
                          ? context.colorScheme.primary
                          : null,
                    ),
                    title: Text(mode.label),
                    subtitle: Text(mode.description),
                    isSelected: mode == current,
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      if (mode != current) {
                        ref.read(setupActionProvider.notifier).changeMode(mode);
                        // 方案八第6项： the routing rule names the
                        // same focused node as everywhere else.
                        ref
                            .read(scenePickProvider.notifier)
                            .syncFocusSelection();
                      }
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openScenePick() {
    unawaited(
      showNestedSheet<void>(
        context,
        builder: (_) => ListView(
          shrinkWrap: true,
          padding: context.listInsets.page().copyWith(top: 12, bottom: 20),
          children: const [ScenePickCard()],
        ),
      ),
    );
  }

  String _scenarioLabel(OverseasScenario scenario) {
    final l10n = context.appLocalizations;
    return switch (scenario.canonical) {
      OverseasScenario.general => l10n.sceneGeneral,
      OverseasScenario.work => l10n.sceneOfficeSocial,
      _ => l10n.overseasScenarioAi,
    };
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
    final traffic = ref.watch(
      trafficsProvider.select((state) => state.list.safeLast(const Traffic())),
    );
    final scenario = ref.watch(overseasScenarioProvider).canonical;
    // Scheme 5 section 15: the connect row names the current scene's
    // node, so a scene pick that lands a new node shows here at once
    // (the group selection updates before the core switch debounces).
    // Global routing names the GLOBAL selection instead, which is what
    // actually carries the traffic then.
    final sceneGroup = scenarioGroupFor(
      groups,
      scenario,
      app: ref.watch(aiAppProvider),
    );
    final sceneNode = sceneGroup?.getCurrentSelectedName(
      selectedMap[sceneGroup.name] ?? '',
    );
    // 方案八第4项： one focused node for the whole system. The focus
    // wins whenever it still exists; group selections only seed it
    // before the first pick.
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
    ref.listen(focusedNodeProvider, (previous, next) {
      if (next != null && next != previous) _scrollToNode(next);
    });
    final scenePick = ref.watch(scenePickProvider);
    final connection = homeConnectionStateOf(
      isStart: running,
      coreStatus: ref.watch(coreStatusProvider),
    );
    final stopReason = ref.watch(coreStopReasonProvider);
    final status = switch (connection) {
      HomeConnectionState.connected => [
        l10n.homeConnected,
        if (mode == Mode.direct) l10n.modeDirectConnection,
        if (runTime != null) getTimeText(runTime),
        '↑ ${traffic.up.traffic.show}/s ↓ ${traffic.down.traffic.show}/s',
      ].join(' · '),
      HomeConnectionState.connecting => l10n.connecting,
      HomeConnectionState.disconnected =>
        stopReason == null || stopReason.isEmpty
            ? l10n.homeNotConnected
            : '${l10n.homeNotConnected} · $stopReason',
    };
    final accountStrip = _accountStrip(context);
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
                // Scheme 5 section 9: the top block's text runs one
                // size smaller than the node list below it.
                child: ListTextScope(
                  scale: ListTextScale.compact,
                  child: generateSection(
                    items: [
                      ListItem.toggle(
                        leading: const GlyphIcon(AppGlyphs.vpn),
                        // 方案八第4项： the first row is connection
                        // state only — 未连接 with no node stored in
                        // it; the node, timer and rates appear once
                        // connected.
                        title: EmojiText(
                          switch (connection) {
                            HomeConnectionState.connected =>
                              mode == Mode.direct
                                  ? l10n.modeDirectConnection
                                  : nodeName ?? l10n.homeConnected,
                            HomeConnectionState.connecting => l10n.connecting,
                            HomeConnectionState.disconnected =>
                              l10n.homeNotConnected,
                          },
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          connection == HomeConnectionState.disconnected &&
                                  (stopReason == null || stopReason.isEmpty)
                              ? localizeZh('选好节点后点按开关连接')
                              : status,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        value: connection != HomeConnectionState.disconnected,
                        onChanged: _setRunning,
                      ),
                      DecorationListItem(
                        leading: const GlyphIcon(AppGlyphs.rules),
                        title: Text(l10n.homeRoutingRule),
                        subtitle: Text(
                          mode == Mode.direct
                              ? '${mode.label} · ${mode.description}'
                              : mode.label,
                        ),
                        trailing: const GlyphIcon(AppGlyphs.chevronForward),
                        onPressed: () => _openRoutingRule(mode),
                      ),
                      DecorationListItem(
                        leading: const GlyphIcon(AppGlyphs.target),
                        title: Text(l10n.homeScenePick),
                        subtitle: Text(
                          scenePick.verifying
                              ? '${_scenarioLabel(scenario)} · '
                                    '${l10n.sceneVerifying}'
                              : scenePick.phase == ScenePickPhase.failed
                              ? '${_scenarioLabel(scenario)} · '
                                    '${l10n.homeScenePickFailedKeepNode}'
                              : nodeName == null
                              ? _scenarioLabel(scenario)
                              : '${_scenarioLabel(scenario)} · $nodeName',
                        ),
                        trailing: const GlyphIcon(AppGlyphs.chevronForward),
                        onPressed: _openScenePick,
                      ),
                      DecorationListItem(
                        leading: const GlyphIcon(AppGlyphs.bolt),
                        title: Text(l10n.homeConnectivityTest),
                        subtitle: Text(
                          _testing
                              ? homeConnectivityParagraph(
                                  ['${l10n.homeConnectivityTesting}：$_testStep'],
                                  chinese:
                                      Localizations.localeOf(
                                        context,
                                      ).languageCode ==
                                      'zh',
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
                          // One paragraph, wraps naturally, never
                          // truncated or shrunk to fit one line.
                          title: Text(
                            homeConnectivityParagraph(
                              [for (final result in _testResults) result.text],
                              chinese:
                                  Localizations.localeOf(
                                    context,
                                  ).languageCode ==
                                  'zh',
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
                    ],
                  ),
                ),
              ),
              if (accountStrip != null)
                HomeFocusBlock(order: 2, child: accountStrip),
              if (isPureVpnFlavor &&
                  connection == HomeConnectionState.disconnected)
                HomeFocusBlock(
                  order: 2.5,
                  child: generateSection(
                    items: [
                      DecorationListItem(
                        leading: const GlyphIcon(AppGlyphs.info),
                        title: Text(localizeZh('连接互斥提示')),
                        subtitle: Text(localizeZh(connectionExclusionNote)),
                      ),
                    ],
                  ),
                ),
              HomeFocusBlock(
                order: 3,
                child: _nodeSection(context, selection?.node),
              ),
            ],
          ),
        ),
      ),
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
      'trial' => localizeZh(
        isPureVpnFlavor
            ? '免费试用中 · 试用流量用完或到期后充值继续使用'
            : '免费试用中 · 试用期仅 VPN，充值后开通 AI',
      ),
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
