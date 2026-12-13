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
import 'package:shtong/views/proxies/card.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum _Route { scene, config, proxy, direct }

/// v0.2.0 home: connection switch, global routing segment (scene first),
/// connectivity test and the grouped node list on one screen.
class HomeView extends ConsumerStatefulWidget {
  const HomeView({super.key});

  @override
  ConsumerState<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends ConsumerState<HomeView> {
  _Route? _route;
  var _nodeQuery = '';

  _Route _routeOf(Mode mode) {
    return switch (mode) {
      Mode.global => _Route.proxy,
      Mode.direct => _Route.direct,
      Mode.rule => _route == _Route.config ? _Route.config : _Route.scene,
    };
  }

  void _setRoute(_Route route) {
    setState(() => _route = route);
    final mode = switch (route) {
      _Route.scene || _Route.config => Mode.rule,
      _Route.proxy => Mode.global,
      _Route.direct => Mode.direct,
    };
    if (ref.read(patchClashConfigProvider).mode != mode) {
      ref.read(setupActionProvider.notifier).changeMode(mode);
    }
  }

  void _setRunning(bool value) {
    if (system.isIOS) {
      unawaited(ref.read(setupActionProvider.notifier).setRunning(value));
    } else if (system.isAndroid) {
      ref
          .read(vpnSettingProvider.notifier)
          .update((state) => state.copyWith(enable: value));
    } else {
      unawaited(ref.read(setupActionProvider.notifier).setRunning(value));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final mode = ref.watch(
      patchClashConfigProvider.select((state) => state.mode),
    );
    final route = _routeOf(mode);
    final running = ref.watch(isStartProvider);
    final runTime = ref.watch(runTimeProvider);
    final selection = currentSelectionOf(
      mode: mode,
      groups: ref.watch(groupsProvider),
      selectedMap: ref.watch(selectedMapProvider),
    );
    final traffic = ref.watch(
      trafficsProvider.select((state) => state.list.safeLast(const Traffic())),
    );
    final groups = ref.watch(currentGroupsStateProvider).value;
    final status = running
        ? [
            l10n.homeConnected,
            if (selection != null) selection.node,
            if (runTime != null) getTimeText(runTime),
            '↑ ${traffic.up.traffic.show}/s ↓ ${traffic.down.traffic.show}/s',
          ].join(' · ')
        : l10n.homeNotConnected;
    return Scaffold(
      title: l10n.appDisplayTitle,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.qrCode,
          tooltip: l10n.qrcode,
          onPressed: () =>
              unawaited(BaseNavigator.push(context, const ScanPage())),
        ),
        IconButtonData(
          glyph: AppGlyphs.add,
          tooltip: l10n.addProfile,
          onPressed: () => ref
              .read(currentPageLabelProvider.notifier)
              .toPage(PageLabel.config),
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
                      title: Text(
                        running ? l10n.homeConnected : l10n.homeNotConnected,
                      ),
                      subtitle: Text(status),
                      value: running,
                      onChanged: _setRunning,
                    ),
                  ],
                ),
              ),
              HomeFocusBlock(order: 2, child: _accountStrip(context)),
              HomeFocusBlock(
                order: 3,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    context.listInsets.margin,
                    12,
                    context.listInsets.margin,
                    4,
                  ),
                  child: SegmentedControl<_Route>(
                    size: TonalButtonSize.section,
                    stretches: true,
                    segments: [
                      (_Route.scene, l10n.homeRouteScene),
                      (_Route.config, l10n.homeRouteConfig),
                      (_Route.proxy, l10n.homeRouteProxy),
                      (_Route.direct, l10n.direct),
                    ],
                    value: route,
                    onChanged: _setRoute,
                  ),
                ),
              ),
              if (route == _Route.scene)
                HomeFocusBlock(
                  order: 4,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      context.listInsets.margin,
                      8,
                      context.listInsets.margin,
                      4,
                    ),
                    child: const ScenePickCard(),
                  ),
                ),
              HomeFocusBlock(
                order: 5,
                onActivate: groups.isEmpty
                    ? null
                    : () => unawaited(
                        ref
                            .read(proxiesActionProvider.notifier)
                            .delayTestGroups(groups),
                      ),
                child: generateSection(
                  items: [
                    DecorationListItem(
                      leading: const GlyphIcon(AppGlyphs.bolt),
                      title: Text(l10n.homeConnectivityTest),
                      subtitle: Text(l10n.actionDelayTest),
                      onPressed: groups.isEmpty
                          ? null
                          : () => unawaited(
                              ref
                                  .read(proxiesActionProvider.notifier)
                                  .delayTestGroups(groups),
                            ),
                    ),
                  ],
                ),
              ),
              HomeFocusBlock(
                order: 6,
                child: _nodeSection(context, route, selection?.node),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Trial status / balance strip: remaining trial traffic and days,
  /// or the unified balance, with a recharge entry (sections 6, 9).
  Widget _accountStrip(BuildContext context) {
    final state = ref.watch(xboardProvider);
    if (!state.authed) return const SizedBox.shrink();
    final trial = state.trial;
    final balance = state.balanceCents;
    if (trial == null && balance == null) return const SizedBox.shrink();
    final days = state.aiLocked ? trial?.daysLeft() : null;
    final title = state.aiLocked
        ? '免费试用中 · 试用期仅 VPN，充值后开通 AI'
        : '余额 ${formatCents(balance ?? 0)}';
    final subtitle = [
      if (state.aiLocked && trial != null && trial.trafficTotalBytes > 0)
        '试用流量剩余 ${formatBytes(trial.remainingBytes)}'
            ' / ${formatBytes(trial.trafficTotalBytes)}',
      if (days != null) '剩余 $days 天',
      if (!state.aiLocked && balance != null && balance < 500) '余额不足 ¥5，请及时充值',
    ].join(' · ');
    return generateSection(
      items: [
        DecorationListItem(
          leading: const GlyphIcon(AppGlyphs.addCircle),
          title: Text(title),
          subtitle: subtitle.isEmpty ? null : Text(subtitle),
          trailing: const Text('充值'),
          onPressed: () =>
              unawaited(BaseNavigator.push(context, const XboardBalanceView())),
        ),
      ],
    );
  }

  /// Home node list (plan3 items 1-2): one flat list for every route,
  /// no country/region grouping or folding; favorites and recent nodes
  /// first, then delay ascending, region shown inside the row. Exactly
  /// one node carries the check, matching the effective selection.
  Widget _nodeSection(BuildContext context, _Route route, String? current) {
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
    if (route == _Route.scene) {
      final rankedNames = {
        for (final node in rankScenarioNodes(catalog, scenario)) node.name,
      };
      nodes = [
        for (final node in nodes)
          if (rankedNames.contains(node.name)) node,
        for (final node in nodes)
          if (!rankedNames.contains(node.name)) node,
      ];
    }
    nodes = sortHomeNodes(nodes);
    final query = _nodeQuery.trim();
    if (query.isNotEmpty) nodes = filterCatalog(nodes, query);
    final memory = route == _Route.scene
        ? ref.watch(sceneNodeMemoryProvider).of(scenario)
        : null;
    final checked = effectiveSelectedNodeName(
      nodes,
      preferred: memory?.nodeName ?? current,
    );
    return generateSection(
      title: '节点',
      items: [
        FormRow(
          title: '搜索节点',
          trailing: FormRowTextField(
            hintText: '名称 / 地区',
            autocorrect: false,
            onChanged: (value) => setState(() => _nodeQuery = value),
          ),
        ),
        if (nodes.isEmpty)
          DecorationListItem(
            title: Text(context.appLocalizations.homeNoNodes),
            onPressed: () {},
          ),
        for (final node in nodes.take(120))
          _nodeRow(
            context,
            route: route,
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
    required _Route route,
    required OverseasScenario scenario,
    required CatalogNode node,
    required bool checked,
    required bool manual,
    required bool trial,
  }) {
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
          node.region,
          '${formatProxyRate(rate)} 倍率',
          if (node.online == true) '在线',
          if (manual) '已手动指定',
          if (locked) '充值后可用',
        ].join(' · '),
      ),
      trailing: Text(
        delay == null
            ? ''
            : delay > 0
            ? '$delay ms'
            : context.appLocalizations.delayFailed,
        style: TextStyle(color: context.colorScheme.delayColor(delay)),
      ),
      onPressed: locked
          ? () => unawaited(
              BaseNavigator.push(context, const XboardBalanceView()),
            )
          : route == _Route.scene
          ? () => unawaited(
              ref
                  .read(scenePickProvider.notifier)
                  .applyManual(scenario, node.name),
            )
          : node.groupName == null || node.groupType == null
          ? null
          : () => selectGroupProxy(
              ref,
              groupName: node.groupName!,
              groupType: node.groupType!,
              proxyName: node.name,
            ),
    );
  }
}

/// One focusable home block (plan3 item 3): touch, keyboard arrows/Tab
/// and TV remote all land here in visual order, the focused block is
/// ringed, and Enter / remote select / Space runs [onActivate]. Inner
/// controls stay reachable as the next stops after the block itself,
/// so no home area is a focus dead zone.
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
