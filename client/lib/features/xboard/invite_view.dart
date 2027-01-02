import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/state.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/ui/ui.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models.dart';
import 'state.dart';

class XboardInviteView extends ConsumerStatefulWidget {
  const XboardInviteView({super.key});

  @override
  ConsumerState<XboardInviteView> createState() => _XboardInviteViewState();
}

class _XboardInviteViewState extends ConsumerState<XboardInviteView> {
  @override
  void initState() {
    super.initState();
    unawaited(
      ref
          .read(xboardProvider.notifier)
          .refreshInvite()
          .catchError((Object _) {}),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(xboardProvider);
    final appLocalizations = context.appLocalizations;
    final invite = state.invite;
    return Scaffold(
      title: appLocalizations.xboardInvite,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.add,
          tooltip: appLocalizations.xboardInviteGenerate,
          onPressed: () {
            unawaited(
              globalState.safeRun(
                () => ref.read(xboardProvider.notifier).generateInviteCode(),
                silence: false,
                title: appLocalizations.xboardInviteGenerate,
              ),
            );
          },
        ),
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: appLocalizations.xboardRefresh,
          isLoading: state.busy,
          onPressed: () {
            unawaited(
              globalState.safeRun(
                () => ref.read(xboardProvider.notifier).refreshInvite(),
                silence: false,
                title: appLocalizations.xboardInvite,
              ),
            );
          },
        ),
      ],
      body: NullStatusSwitcher(
        isLoading: invite == null && state.busy,
        child: ListView(
          padding: context.listInsets.page().copyWith(
            top: context.sectionsTopPadding,
            bottom: 20 + context.bottomInset,
          ),
          children: [
            if (invite != null)
              generateSection(
                items: [
                  DecorationListItem(
                    title: Text(appLocalizations.xboardInviteInvited),
                    trailing: Text(invite.invitedCount.toString()),
                  ),
                  DecorationListItem(
                    leading: const GlyphIcon(AppGlyphs.info),
                    title: Text(localizeZh('邀请奖励（赠送天数与流量）')),
                    subtitle: Text(
                      localizeZh(
                        '好友经邀请注册并首次连接，双方各 +5GB'
                        '（被邀请人首周共 15GB，含试用 10GB/7天）；'
                        '好友首个有效使用日，双方各 +7天+10GB'
                        '（每年上限 10 人）；好友充值不产生分成。'
                        '进度与账本在「我的—奖励中心」查看',
                      ),
                      style: AppTextStyle.custom(
                        context,
                        size: 14,
                        leading: 19,
                      ).copyWith(color: context.colorScheme.onSurfaceVariant),
                    ),
                  ),
                  if (invite.commissionAvailable > 0)
                    DecorationListItem(
                      title: Text(localizeZh('存量赠送余额（兑现中）')),
                      trailing: Text(formatCents(invite.commissionAvailable)),
                    ),
                  for (final code in invite.codes)
                    DecorationListItem(
                      leading: const GlyphIcon(AppGlyphs.link),
                      title: Text(code.code),
                      trailing: Text(appLocalizations.xboardInviteCopy),
                      onPressed: () {
                        unawaited(dialogs.copy(code.code));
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
