import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/form/form.dart';
import 'package:shtong/features/quick_connect/logic.dart';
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

/// Home (Shadowrocket-style): one top card with node connect, scene
/// pick and connectivity test, then every node in one flat list (no
/// region grouping or folding), exactly one checked. Routing is fixed
/// smart routing (Mode.rule); blocks are focusable in visual order.
class HomeView extends ConsumerStatefulWidget {
  const HomeView({super.key});

  @override
  ConsumerState<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends ConsumerState<HomeView> {
  var _nodeQuery = '';
  var _testing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(patchClashConfigProvider).mode != Mode.rule) {
        ref.read(setupActionProvider.notifier).changeMode(Mode.rule);
      }
    });
  }

  void _setRunning(bool value) {
    if (system.isAndroid) {
      ref
          .read(vpnSettingProvider.notifier)
          .update((state) => state.copyWith(enable: value));
    } else {
      unawaited(
        ref
            .read(setupActionProvider.notifier)
            .setRunning(value)
            .then<void>(
              (_) {},
              onError: (Object error) {
                if (mounted) {
                  dialogs.showBanner(
                    error.toString(),
                    level: BannerLevel.error,
                  );
                }
              },
            ),
      );
    }
  }

  Future<void> _connectivityTest(List<Group> groups) async {
    if (_testing || groups.isEmpty) return;
    setState(() => _testing = true);
    try {
      await ref.read(proxiesActionProvider.notifier).delayTestGroups(groups);
    } finally {
      if (mounted) setState(() => _testing = false);
    }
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
      OverseasScenario.work => l10n.sceneWork,
      _ => l10n.overseasScenarioAi,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final running = ref.watch(isStartProvider);
    final runTime = ref.watch(runTimeProvider);
    final selection = currentSelectionOf(
      mode: Mode.rule,
      groups: ref.watch(groupsProvider),
      selectedMap: ref.watch(selectedMapProvider),
    );
    final traffic = ref.watch(
      trafficsProvider.select((state) => state.list.safeLast(const Traffic())),
    );
    final groups = ref.watch(currentGroupsStateProvider).value;
    final scenario = ref.watch(overseasScenarioProvider).canonical;
    final nodeName = selection?.node;
    final status = running
        ? [
            l10n.homeConnected,
            if (runTime != null) getTimeText(runTime),
            '↑ ${traffic.up.traffic.show}/s ↓ ${traffic.down.traffic.show}/s',
          ].join(' · ')
        : l10n.homeNotConnected;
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
            padding: context.listInsets.page().copyWith(
              top: context.sectionsTopPadding,
              bottom: 20 + context.bottomInset,
            ),
            children: [
              HomeFocusBlock(
                order: 1,
                onActivate: () => _setRunning(!running),
                child: generateSection(
                  items: [
                    ListItem.toggle(
                      leading: const GlyphIcon(AppGlyphs.vpn),
                      title: EmojiText(
                        nodeName ?? l10n.homeNotConnected,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(status),
                      value: running,
                      onChanged: _setRunning,
                    ),
                    DecorationListItem(
                      leading: const GlyphIcon(AppGlyphs.target),
                      title: Text(l10n.homeScenePick),
                      subtitle: Text(_scenarioLabel(scenario)),
                      trailing: const GlyphIcon(AppGlyphs.chevronForward),
                      onPressed: _openScenePick,
                    ),
                    DecorationListItem(
                      leading: const GlyphIcon(AppGlyphs.bolt),
                      title: Text(l10n.homeConnectivityTest),
                      subtitle: Text(l10n.actionDelayTest),
                      trailing: _testing ? const Text('…') : null,
                      onPressed: groups.isEmpty
                          ? null
                          : () => unawaited(_connectivityTest(groups)),
                    ),
                  ],
                ),
              ),
              if (accountStrip != null)
                HomeFocusBlock(order: 2, child: accountStrip),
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
      'trial' => '免费试用中 · 试用期仅 VPN，充值后开通 AI',
      'banned' => l10n.accountStatusBanned,
      _ => l10n.accountStatusInsufficient,
    };
    final subtitle = [
      if (state.balanceCents != null)
        '${l10n.xboardBalance} ${formatCents(state.balanceCents!)}',
      if (state.aiLocked && trial != null && trial.trafficTotalBytes > 0)
        '试用流量剩余 ${formatBytes(trial.remainingBytes)}'
            ' / ${formatBytes(trial.trafficTotalBytes)}',
      if (days != null) '剩余 $days 天',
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

  /// All nodes (login grants every node) in one flat list: scene
  /// candidates first, favorites and recent nodes ahead, then delay
  /// ascending, region inside the row, searchable. Exactly one node
  /// carries the check, matching the effective selection; tapping
  /// selects it for the current scene, the info button opens details.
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
    var nodes = [
      for (final node in catalog)
        if (node.inSubscription) node,
    ];
    final rankedNames = {
      for (final node in rankScenarioNodes(catalog, scenario)) node.name,
    };
    nodes = [
      for (final node in nodes)
        if (rankedNames.contains(node.name)) node,
      for (final node in nodes)
        if (!rankedNames.contains(node.name)) node,
    ];
    nodes = sortHomeNodes(nodes);
    final query = _nodeQuery.trim();
    if (query.isNotEmpty) nodes = filterCatalog(nodes, query);
    final memory = ref.watch(sceneNodeMemoryProvider).of(scenario);
    final checked = effectiveSelectedNodeName(
      nodes,
      preferred: memory?.nodeName ?? current,
    );
    return generateSection(
      title: l10n.homeAllNodes,
      items: [
        FormRow(
          title: l10n.search,
          trailing: FormRowTextField(
            hintText: '名称 / 地区',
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
    return DecorationListItem(
      isSelected: checked,
      leading: GlyphIcon(
        checked ? AppGlyphs.check : AppGlyphs.proxies,
        color: checked ? context.colorScheme.primary : null,
      ),
      title: EmojiText(node.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [
          if (node.region.isNotEmpty) node.region,
          if (node.type.isNotEmpty) node.type.toUpperCase(),
          '${formatProxyRate(rate)} 倍率',
          if (node.online == true) '在线',
          if (manual) '已手动指定',
          if (locked) '充值后可用',
        ].join(' · '),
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
            style: TextStyle(color: context.colorScheme.delayColor(delay)),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: () => _showDetail(context, scenario, node),
            child: const GlyphIcon(AppGlyphs.info),
          ),
        ],
      ),
      onPressed: locked
          ? () => unawaited(
              BaseNavigator.push(context, const XboardBalanceView()),
            )
          : () => unawaited(
              ref
                  .read(scenePickProvider.notifier)
                  .applyManual(scenario, node.name),
            ),
    );
  }

  void _showDetail(
    BuildContext context,
    OverseasScenario scenario,
    CatalogNode node,
  ) {
    final l10n = context.appLocalizations;
    final locked = ref.read(xboardProvider).aiLocked && (node.rate ?? 1) > 1;
    unawaited(
      showNestedSheet<void>(
        context,
        builder: (sheetContext) => ListView(
          shrinkWrap: true,
          padding: context.listInsets.page().copyWith(top: 12, bottom: 20),
          children: [
            generateSection(
              title: l10n.nodeDetail,
              items: [
                DecorationListItem(
                  title: EmojiText(node.name, maxLines: 2),
                  subtitle: Text(
                    [
                      if (node.region.isNotEmpty) node.region,
                      if (node.type.isNotEmpty) node.type.toUpperCase(),
                      '${formatProxyRate(node.rate ?? 1)}x',
                      if (node.delayMs != null && node.delayMs! > 0)
                        '${node.delayMs} ms',
                      if (locked) '充值后可用',
                    ].join(' · '),
                  ),
                ),
                DecorationListItem(
                  leading: const GlyphIcon(AppGlyphs.checkCircle),
                  title: Text(locked ? l10n.xboardRecharge : l10n.select),
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    if (locked) {
                      unawaited(
                        BaseNavigator.push(context, const XboardBalanceView()),
                      );
                    } else {
                      unawaited(
                        ref
                            .read(scenePickProvider.notifier)
                            .applyManual(scenario, node.name),
                      );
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
