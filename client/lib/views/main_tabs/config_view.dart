import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/form/form.dart';
import 'package:shtong/features/xboard/ai_common.dart';
import 'package:shtong/features/quick_connect/scene_pick.dart';
import 'package:shtong/features/xboard/ai_models_view.dart';
import 'package:shtong/features/xboard/server_groups_view.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/providers/providers.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/views/config/rules.dart';
import 'package:shtong/views/connection/requests.dart';
import 'package:shtong/views/profiles/profiles.dart';
import 'package:shtong/views/resources.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'stats_logic.dart';
import 'usage_pages.dart';

/// 方案十二第5项： the retired 配置 tab's three blocks — rules /
/// test rule / rule sets; config / requests / resources; VPN stats
/// / Token stats / AI model config — now live in 我的 as its 规则
/// area. One definition, rendered by MineView; ConfigView remains
/// only as a legacy page shell.
List<Widget> configSections(BuildContext context) {
  final l10n = context.appLocalizations;
  return [
    generateSection(
      title: localizeZh('规则'),
      items: [
        ListItem.open(
          leading: const GlyphIcon(AppGlyphs.rulePresets),
          title: Text(l10n.rules),
          widget: const AddedRulesView(),
        ),
        ListItem.open(
          leading: const GlyphIcon(AppGlyphs.target),
          title: Text(l10n.configTestRule),
          widget: const RuleTestView(),
        ),
        ListItem.open(
          leading: const GlyphIcon(AppGlyphs.resources),
          title: Text(l10n.ruleProviders),
          widget: const ResourcesView(),
        ),
      ],
    ),
    generateSection(
      items: [
        ListItem.open(
          leading: const GlyphIcon(AppGlyphs.profiles),
          title: Text(l10n.profiles),
          widget: const ProfilesView(),
        ),
        ListItem.open(
          leading: const GlyphIcon(AppGlyphs.requests),
          title: Text(l10n.requests),
          widget: const RequestsView(),
        ),
        ListItem.open(
          leading: const GlyphIcon(AppGlyphs.resources),
          title: Text(l10n.resources),
          subtitle: Text(l10n.geoResources),
          widget: const ResourcesView(),
        ),
      ],
    ),
    generateSection(
      items: [
        ListItem.open(
          leading: const GlyphIcon(AppGlyphs.dataUsage),
          title: Text(l10n.configVpnStats),
          widget: const VpnTrafficView(),
        ),
        if (!isPureVpnFlavor)
          ListItem.open(
            leading: const GlyphIcon(AppGlyphs.sparkle),
            title: Text(l10n.configTokenStats),
            widget: const TokenTrafficView(),
          ),
        if (!isPureVpnFlavor)
          ListItem.open(
            leading: const GlyphIcon(AppGlyphs.key),
            title: Text(l10n.configAiModel),
            widget: const AiModelConfigView(),
          ),
      ],
    ),
  ];
}

class ConfigView extends ConsumerStatefulWidget {
  const ConfigView({super.key});

  @override
  ConsumerState<ConfigView> createState() => _ConfigViewState();
}

class _ConfigViewState extends ConsumerState<ConfigView> {
  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final notifier = ref.read(xboardProvider.notifier);
    await notifier.init().catchError((Object _) {});
    if (mounted && ref.read(xboardProvider).authed) {
      await notifier.syncAccountIfStale().catchError((Object _) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final mode = ref.watch(
      patchClashConfigProvider.select((state) => state.mode),
    );
    return Scaffold(
      title: l10n.navConfig,
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: isPureVpnFlavor
            ? [
                generateSection(
                  title: localizeZh('节点配置'),
                  items: [
                    ListItem.open(
                      leading: const GlyphIcon(AppGlyphs.proxies),
                      title: Text(localizeZh('节点配置')),
                      subtitle: Text(localizeZh('权限组与节点级勾选、节点同步')),
                      widget: const XboardServerGroupsView(),
                    ),
                    ListItem.open(
                      leading: const GlyphIcon(AppGlyphs.profiles),
                      title: Text(
                        currentLocale.languageCode == 'zh'
                            ? localizeZh('导入节点')
                            : 'Import Nodes',
                      ),
                      subtitle: Text(localizeZh('订阅与节点来源')),
                      widget: const ProfilesView(),
                    ),
                  ],
                ),
                generateSection(
                  title: l10n.homeRoutingRule,
                  items: [
                    for (final item in Mode.values)
                      DecorationListItem(
                        leading: GlyphIcon(
                          item == mode
                              ? AppGlyphs.checkCircle
                              : AppGlyphs.rules,
                          color: item == mode
                              ? context.colorScheme.primary
                              : null,
                        ),
                        title: Text(item.label),
                        subtitle: Text(item.description),
                        isSelected: item == mode,
                        onPressed: () {
                          if (item != mode) {
                            ref
                                .read(setupActionProvider.notifier)
                                .changeMode(item);
                            ref
                                .read(scenePickProvider.notifier)
                                .syncFocusSelection();
                          }
                        },
                      ),
                    ListItem.open(
                      leading: const GlyphIcon(AppGlyphs.rulePresets),
                      title: Text(l10n.rules),
                      widget: const AddedRulesView(),
                    ),
                    ListItem.open(
                      leading: const GlyphIcon(AppGlyphs.resources),
                      title: Text(l10n.ruleProviders),
                      subtitle: Text(localizeZh('规则集更新状态与版本')),
                      widget: const ResourcesView(),
                    ),
                  ],
                ),
              ]
            : configSections(context),
      ),
    );
  }
}

/// Domain -> added-rule match, decidable locally; profile GEOSITE/RULE-SET
/// rules still need the core and are reported as undecided, not guessed.
class RuleTestView extends ConsumerStatefulWidget {
  const RuleTestView({super.key});

  @override
  ConsumerState<RuleTestView> createState() => _RuleTestViewState();
}

class _RuleTestViewState extends ConsumerState<RuleTestView> {
  final _controller = TextEditingController();
  String? _result;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _test() {
    final rules = ref.read(globalRulesProvider).value ?? const [];
    final match = matchAddedRule(_controller.text, [
      for (final rule in rules)
        (
          action: rule.ruleAction.value,
          content: rule.content ?? '',
          target: rule.ruleTarget ?? '',
        ),
    ]);
    setState(() {
      _result = match == null
          ? context.appLocalizations.ruleTestNoMatch
          : '${match.rule} → ${match.target}';
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    return Scaffold(
      title: l10n.ruleTest,
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [
          generateSection(
            items: [
              DecorationListItem(
                title: FormRowTextField(
                  controller: _controller,
                  hintText: l10n.ruleTestHint,
                  onFieldSubmitted: (_) => _test(),
                ),
              ),
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.target),
                title: Text(l10n.ruleTest),
                onPressed: _test,
              ),
              if (_result != null) DecorationListItem(title: Text(_result!)),
            ],
          ),
        ],
      ),
    );
  }
}

/// AI model setup for other apps: same overview/keys/templates as the AI
/// tab's model setup, second entry point, one data source.
class AiModelConfigView extends ConsumerStatefulWidget {
  const AiModelConfigView({super.key});

  @override
  ConsumerState<AiModelConfigView> createState() => _AiModelConfigViewState();
}

class _AiModelConfigViewState extends ConsumerState<AiModelConfigView> {
  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final notifier = ref.read(xboardProvider.notifier);
    await notifier.init().catchError((Object _) {});
    if (mounted && ref.read(xboardProvider).authed) {
      await notifier.refreshAiOverview().catchError((Object _) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final state = ref.watch(xboardProvider);
    final overview = state.aiOverview;
    return Scaffold(
      title: l10n.configAiModel,
      body: overview == null
          ? ListView(
              padding: context.listInsets.page().copyWith(
                top: context.sectionsTopPadding,
              ),
              children: [
                generateSection(
                  items: [
                    DecorationListItem(
                      title: Text(
                        state.authed ? l10n.loading : l10n.aiLoginFirst,
                      ),
                    ),
                  ],
                ),
              ],
            )
          : AiModelsTab(
              overview: overview,
              onGoChat: (modelId) {
                ref.read(aiPendingModelProvider.notifier).pick(modelId);
                ref
                    .read(currentPageLabelProvider.notifier)
                    .toPage(PageLabel.ai);
              },
            ),
    );
  }
}
