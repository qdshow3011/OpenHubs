import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/form/form.dart';
import 'package:shtong/features/quick_connect/logic.dart';
import 'package:shtong/features/quick_connect/scenario.dart';
import 'package:shtong/features/quick_connect/scene_memory.dart';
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
  final _folded = <String>{};
  var _foldInit = false;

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
    if (!_foldInit && groups.isNotEmpty) {
      _foldInit = true;
      _folded.addAll(groups.skip(1).map((group) => group.name));
    }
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
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [
          generateSection(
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
          _accountStrip(context),
          Padding(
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
          if (route == _Route.scene)
            Padding(
              padding: EdgeInsets.fromLTRB(
                context.listInsets.margin,
                8,
                context.listInsets.margin,
                4,
              ),
              child: const ScenePickCard(),
            ),
          generateSection(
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
          if (route == _Route.scene)
            ..._sceneNodeSections(context)
          else ...[
            if (groups.isEmpty)
              generateSection(
                items: [DecorationListItem(title: Text(l10n.homeNoNodes))],
              ),
            for (final group in groups) _groupSection(context, group),
          ],
        ],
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
    final days = trial?.daysLeft();
    final title = state.aiLocked
        ? '免费试用中 · 试用期仅 VPN，充值后开通 AI'
        : '余额 ${formatCents(balance ?? 0)}';
    final subtitle = [
      if (trial != null && trial.trafficTotalBytes > 0)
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

  /// Home node list for the current scene (section 17): name, region,
  /// delay, rate and online state on the first screen, delay-sorted
  /// with favorites/recent first, searchable; tapping a node is the
  /// scene's manual adjustment. Trial users see high-rate nodes locked.
  List<Widget> _sceneNodeSections(BuildContext context) {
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
    final memory = ref.watch(sceneNodeMemoryProvider).of(scenario);
    final ranked = rankScenarioNodes(catalog, scenario);
    final rankedNames = {for (final node in ranked) node.name};
    var nodes = [
      for (final node in catalog)
        if (node.inSubscription) node,
    ];
    nodes = sortCatalog(nodes, NodeSort.delay);
    nodes = [
      for (final node in nodes)
        if (rankedNames.contains(node.name)) node,
      for (final node in nodes)
        if (!rankedNames.contains(node.name)) node,
    ];
    final query = _nodeQuery.trim();
    if (query.isNotEmpty) nodes = filterCatalog(nodes, query);
    final trial = xboard.aiLocked;
    return [
      generateSection(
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
            ),
          for (final node in nodes.take(120))
            _sceneNodeRow(context, scenario, node, memory, trial),
        ],
      ),
    ];
  }

  Widget _sceneNodeRow(
    BuildContext context,
    OverseasScenario scenario,
    CatalogNode node,
    SceneNodeMemory? memory,
    bool trial,
  ) {
    final selected = memory?.nodeName == node.name || node.selected;
    final rate = node.rate ?? 1;
    final locked = trial && rate > 1;
    final delay = node.delayMs;
    return DecorationListItem(
      leading: GlyphIcon(
        selected ? AppGlyphs.checkCircle : AppGlyphs.proxies,
        color: selected ? context.colorScheme.primary : null,
      ),
      title: EmojiText(node.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [
          node.region,
          '${formatProxyRate(rate)} 倍率',
          if (node.online == true) '在线',
          if (memory?.manual == true && memory?.nodeName == node.name) '已手动指定',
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
          : () => unawaited(
              ref
                  .read(scenePickProvider.notifier)
                  .applyManual(scenario, node.name),
            ),
    );
  }

  Widget _groupSection(BuildContext context, Group group) {
    final selected = ref.watch(selectedProxyNameProvider(group.name));
    final folded = _folded.contains(group.name);
    return generateSection(
      title: group.name,
      actions: [
        IconButtonData(
          glyph: AppGlyphs.bolt,
          tooltip: context.appLocalizations.delayTest,
          onPressed: () => unawaited(
            ref
                .read(proxiesActionProvider.notifier)
                .delayTestPageGroup(group.name),
          ),
        ),
        IconButtonData(
          glyph: folded ? AppGlyphs.chevronDown : AppGlyphs.chevronUp,
          tooltip: group.name,
          onPressed: () => setState(() {
            folded ? _folded.remove(group.name) : _folded.add(group.name);
          }),
        ),
      ],
      items: [
        if (!folded)
          for (final proxy in group.all)
            _NodeRow(
              group: group,
              proxy: proxy,
              selected: proxy.name == selected,
            ),
      ],
    );
  }
}

class _NodeRow extends ConsumerWidget {
  const _NodeRow({
    required this.group,
    required this.proxy,
    required this.selected,
  });

  final Group group;
  final Proxy proxy;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final delay = ref.watch(
      delayProvider(proxyName: proxy.name, testUrl: group.testUrl),
    );
    final phase = ref.watch(
      delayTestPhaseProvider(proxyName: proxy.name, testUrl: group.testUrl),
    );
    return GestureDetector(
      onLongPress: () => _showDetail(context, ref),
      child: DecorationListItem(
        leading: GlyphIcon(
          selected ? AppGlyphs.checkCircle : AppGlyphs.proxies,
          color: selected ? context.colorScheme.primary : null,
        ),
        title: EmojiText(
          proxy.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(proxy.type),
        trailing: Text(
          phase != null
              ? '…'
              : delay == null
              ? ''
              : delay > 0
              ? '$delay ms'
              : context.appLocalizations.delayFailed,
          style: TextStyle(color: context.colorScheme.delayColor(delay)),
        ),
        onPressed: () => selectGroupProxy(
          ref,
          groupName: group.name,
          groupType: group.type,
          proxyName: proxy.name,
        ),
      ),
    );
  }

  void _showDetail(BuildContext context, WidgetRef ref) {
    final l10n = context.appLocalizations;
    showNestedSheet<void>(
      context,
      builder: (_) => ListView(
        shrinkWrap: true,
        padding: context.listInsets.page().copyWith(top: 12, bottom: 20),
        children: [
          generateSection(
            title: proxy.name,
            items: [
              DecorationListItem(
                title: Text(proxy.type),
                trailing: Text(proxy.type),
              ),
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.bolt),
                title: Text(l10n.delayTest),
                onPressed: () {
                  Navigator.of(context).pop();
                  unawaited(
                    ref
                        .read(proxiesActionProvider.notifier)
                        .proxyDelayTest(proxy, group.testUrl),
                  );
                },
              ),
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.checkCircle),
                title: Text(l10n.select),
                onPressed: () {
                  Navigator.of(context).pop();
                  selectGroupProxy(
                    ref,
                    groupName: group.name,
                    groupType: group.type,
                    proxyName: proxy.name,
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
