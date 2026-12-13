import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/features/xboard/plans_view.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/features/xboard/view.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/views/tools.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'usage_pages.dart';

/// v0.2.0 Me tab: account header, user center, overall usage and system
/// settings (both keep their existing internals, only the entry moved).
class MineView extends ConsumerStatefulWidget {
  const MineView({super.key});

  @override
  ConsumerState<MineView> createState() => _MineViewState();
}

class _MineViewState extends ConsumerState<MineView> {
  @override
  void initState() {
    super.initState();
    unawaited(
      ref.read(xboardProvider.notifier).init().catchError((Object _) {}),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final state = ref.watch(xboardProvider);
    final subscribe = state.subscribe;
    return Scaffold(
      title: l10n.navMine,
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [
          generateSection(
            items: [
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.account),
                title: Text(
                  state.authed && state.email.isNotEmpty
                      ? state.email
                      : l10n.registerOrLogin,
                ),
                subtitle: Text(
                  [
                    subscribe?.plan?.name ?? l10n.xboardNoPlan,
                    if (subscribe?.expireDate != null)
                      '${l10n.expireTime} ${subscribe!.expireDate!.show}',
                    if (subscribe != null)
                      '${l10n.configVpnTraffic} '
                          '${formatBytes(subscribe.upload + subscribe.download)}'
                          ' / ${formatBytes(subscribe.transferEnable)}',
                  ].join(' · '),
                ),
              ),
            ],
          ),
          generateSection(
            items: [
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.account),
                title: Text(l10n.navUserCenter),
                widget: const XboardView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.dataUsage),
                title: Text(l10n.mineOverallUsage),
                subtitle: Text(l10n.overallUsageDesc),
                widget: const OverallUsageView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.addCircle),
                title: Text(l10n.aiChatGoShop),
                widget: const XboardPlansView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.tools),
                title: Text(l10n.navSystemSettings),
                widget: const ToolsView(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
