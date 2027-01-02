import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/features/quick_connect/announcements_view.dart';
import 'package:shtong/features/quick_connect/help_view.dart';
import 'package:shtong/features/xboard/ai_common.dart';
import 'package:shtong/features/xboard/balance_view.dart';
import 'package:shtong/features/xboard/billing_view.dart';
import 'package:shtong/features/xboard/invite_view.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/features/xboard/reward_subscription_view.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/features/xboard/view.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/views/tools.dart';

import 'config_view.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 我的 (方案十二第5项）: account entries first, then the 规则 area
/// merged from the retired 配置 tab, settings and logout. No
/// user-center submenu, no shop/plans.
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

  String _statusText(BuildContext context, XboardState state) {
    final l10n = context.appLocalizations;
    if (!state.authed) return l10n.registerOrLogin;
    return switch (state.accountStatus) {
      'trial' => l10n.accountStatusTrial,
      'banned' => l10n.accountStatusBanned,
      'insufficient_balance' => l10n.accountStatusInsufficient,
      _ => l10n.accountStatusActive,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final state = ref.watch(xboardProvider);
    final announcements = state.announcements.length;
    // 完善方案3第6项： 我的页面所有字体缩小1号.
    return scaledText(
      context,
      textScaleMinus1,
      Scaffold(
        title: localizeZh('OpenHubs-我的'),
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
                    state.authed &&
                            (state.accountLabel.isNotEmpty ||
                                state.email.isNotEmpty)
                        ? (state.accountLabel.isEmpty
                              ? state.email
                              : state.accountLabel)
                        : l10n.mineAccount,
                  ),
                  subtitle: Text(_statusText(context, state)),
                  trailing: const GlyphIcon(AppGlyphs.chevronForward),
                  onPressed: () => unawaited(
                    BaseNavigator.push(context, const XboardView()),
                  ),
                ),
                ListItem.open(
                  leading: const GlyphIcon(AppGlyphs.addCircle),
                  title: Text(l10n.mineBalanceRecharge),
                  subtitle: Text(
                    [
                      if (state.balanceCents == null)
                        l10n.accountStatusInsufficient
                      else
                        '${l10n.xboardBalance} ${formatCents(state.balanceCents!)}',
                      // 方案十： unit price + HKD from synced pricing.
                      localizeZh(xboardTrafficPriceLine(state.pricing)),
                    ].join(' · '),
                  ),
                  widget: const XboardBalanceView(),
                ),
                ListItem.open(
                  leading: const GlyphIcon(AppGlyphs.exchanges),
                  title: Text(l10n.mineBilling),
                  subtitle: Text(l10n.mineBillingDesc),
                  widget: const XboardBillingView(),
                ),
                ListItem.open(
                  leading: const GlyphIcon(AppGlyphs.link),
                  title: Text(l10n.mineInvite),
                  widget: const XboardInviteView(),
                ),
                ListItem.open(
                  leading: const GlyphIcon(AppGlyphs.addCircle),
                  title: Text(localizeZh('奖励中心')),
                  subtitle: Text(localizeZh('赠送天数与流量、进度与账本')),
                  widget: const RewardCenterView(),
                ),
                ListItem.open(
                  leading: const GlyphIcon(AppGlyphs.exchanges),
                  title: Text(localizeZh('订阅')),
                  subtitle: Text(
                    localizeZh(
                      state.billingState
                                  ?.line('subscription_subtitle')
                                  .isNotEmpty ==
                              true
                          ? state.billingState!.line('subscription_subtitle')
                          : '三档套餐，年订阅按年扣费',
                    ),
                  ),
                  widget: const SubscriptionView(),
                ),
                ListItem.open(
                  leading: const GlyphIcon(AppGlyphs.info),
                  title: Text(l10n.announcements),
                  trailing: announcements > 0 ? Text('$announcements') : null,
                  widget: const AnnouncementsView(),
                ),
                ListItem.open(
                  leading: const GlyphIcon(AppGlyphs.info),
                  title: Text(l10n.mineHelp),
                  subtitle: Text(localizeZh('客户端使用手册与客服')),
                  widget: const HelpView(),
                ),
                ListItem.open(
                  leading: const GlyphIcon(AppGlyphs.settings),
                  title: Text(l10n.settings),
                  widget: const ToolsView(),
                ),
                if (state.authed)
                  DecorationListItem(
                    leading: const GlyphIcon(AppGlyphs.close),
                    title: Text(
                      l10n.xboardLogout,
                      style: TextStyle(color: context.colorScheme.error),
                    ),
                    onPressed: () =>
                        unawaited(ref.read(xboardProvider.notifier).logout()),
                  ),
              ],
            ),
            ...configSections(context),
          ],
        ),
      ),
    );
  }
}
