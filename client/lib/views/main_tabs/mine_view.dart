import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/features/quick_connect/announcements_view.dart';
import 'package:shtong/features/quick_connect/help_view.dart';
import 'package:shtong/features/xboard/balance_view.dart';
import 'package:shtong/features/xboard/invite_view.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/features/xboard/orders_view.dart';
import 'package:shtong/views/about.dart';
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
                    if (state.aiLocked) '免费试用中 · 充值后开通 AI',
                    if (state.balanceCents != null)
                      '余额 ${formatCents(state.balanceCents!)}',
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
                title: Text('余额充值'),
                subtitle: Text(
                  state.balanceCents == null
                      ? '充值到账后 VPN 与 AI 全部开通'
                      : '当前余额 ${formatCents(state.balanceCents!)}',
                ),
                widget: const XboardBalanceView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.exchanges),
                title: const Text('账单'),
                subtitle: const Text('订单、充值与消费记录'),
                widget: const XboardOrdersView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.link),
                title: Text(l10n.xboardInvite),
                subtitle: const Text('邀请好友，首充达标得奖励'),
                widget: const XboardInviteView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.info),
                title: Text(l10n.announcements),
                widget: const AnnouncementsView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.addCircle),
                title: Text(l10n.aiChatGoShop),
                widget: const XboardPlansView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.info),
                title: const Text('帮助'),
                subtitle: const Text('客户端使用手册与客服'),
                widget: const HelpView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.info),
                title: Text(l10n.about),
                widget: const AboutView(),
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
