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
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// v0.2.2 home (Shadowrocket-style): one top card with node connect,
/// scene pick and connectivity test, then the full node list grouped
/// by region. Routing is fixed smart routing (Mode.rule); the old
/// scene/config/proxy/direct segment is gone everywhere.
class HomeView extends ConsumerStatefulWidget {
  const HomeView({super.key});

  @override
  ConsumerState<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends ConsumerState<HomeView> {
  var _nodeQuery = '';
  final _folded = <String>{};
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
          _accountStrip(context),
          ..._nodeSections(context),
        ],
      ),
    );
  }

  /// Balance-first strip: only trial / insufficient / banned accounts
  /// get a banner row, with a recharge entry. No usage numbers here.
  Widget _accountStrip(BuildContext context) {
    final l10n = context.appLocalizations;
    final state = ref.watch(xboardProvider);
    if (!state.authed) return const SizedBox.shrink();
    final status = state.accountStatus;
    if (status == 'active' || status.isEmpty) {
      return const SizedBox.shrink();
    }
    final title = switch (status) {
      'trial' => l10n.accountStatusTrial,
      'banned' => l10n.accountStatusBanned,
      _ => l10n.accountStatusInsufficient,
    };
    return generateSection(
      items: [
        DecorationListItem(
          leading: const GlyphIcon(AppGlyphs.warning),
          title: Text(title),
          subtitle: state.balanceCents == null
              ? null
              : Text(
                  '${l10n.xboardBalance} ${formatCents(state.balanceCents!)}',
                ),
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

  /// All nodes (login grants every node), grouped by region with
  /// folding, delay-sorted, searchable; tapping selects the node for
  /// the current scene, the info button opens details.
  List<Widget> _nodeSections(BuildContext context) {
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
    final memory = ref.watch(sceneNodeMemoryProvider).of(scenario);
    var nodes = [
      for (final node in catalog)
        if (node.inSubscription) node,
    ];
    nodes = sortCatalog(nodes, NodeSort.delay);
    final query = _nodeQuery.trim();
    if (query.isNotEmpty) nodes = filterCatalog(nodes, query);
    final byRegion = <String, List<CatalogNode>>{};
    for (final node in nodes) {
      byRegion.putIfAbsent(node.region, () => []).add(node);
    }
    return [
      generateSection(
        title: l10n.homeAllNodes,
        items: [
          FormRow(
            title: l10n.search,
            trailing: FormRowTextField(
              hintText: l10n.homeAllNodes,
              autocorrect: false,
              onChanged: (value) => setState(() => _nodeQuery = value),
            ),
          ),
          if (nodes.isEmpty) DecorationListItem(title: Text(l10n.homeNoNodes)),
        ],
      ),
      for (final entry in byRegion.entries)
        generateSection(
          title: entry.key.isEmpty ? l10n.homeAllNodes : entry.key,
          actions: [
            IconButtonData(
              glyph: _folded.contains(entry.key)
                  ? AppGlyphs.chevronDown
                  : AppGlyphs.chevronUp,
              tooltip: entry.key,
              onPressed: () => setState(() {
                _folded.contains(entry.key)
                    ? _folded.remove(entry.key)
                    : _folded.add(entry.key);
              }),
            ),
          ],
          items: [
            if (!_folded.contains(entry.key))
              for (final node in entry.value)
                _nodeRow(context, scenario, node, memory),
          ],
        ),
    ];
  }

  Widget _nodeRow(
    BuildContext context,
    OverseasScenario scenario,
    CatalogNode node,
    SceneNodeMemory? memory,
  ) {
    final l10n = context.appLocalizations;
    final selected = memory?.nodeName == node.name || node.selected;
    final rate = node.rate ?? 1;
    final delay = node.delayMs;
    return DecorationListItem(
      leading: GlyphIcon(
        selected ? AppGlyphs.checkCircle : AppGlyphs.proxies,
        color: selected ? context.colorScheme.primary : null,
      ),
      title: EmojiText(node.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [
          if (node.type.isNotEmpty) node.type.toUpperCase(),
          '${formatProxyRate(rate)}x',
          if (node.online == true) '●',
          if (memory?.manual == true && memory?.nodeName == node.name)
            l10n.select,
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
      onPressed: () => unawaited(
        ref.read(scenePickProvider.notifier).applyManual(scenario, node.name),
      ),
    );
  }

  void _showDetail(
    BuildContext context,
    OverseasScenario scenario,
    CatalogNode node,
  ) {
    final l10n = context.appLocalizations;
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
                    ].join(' · '),
                  ),
                ),
                DecorationListItem(
                  leading: const GlyphIcon(AppGlyphs.checkCircle),
                  title: Text(l10n.select),
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    unawaited(
                      ref
                          .read(scenePickProvider.notifier)
                          .applyManual(scenario, node.name),
                    );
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
