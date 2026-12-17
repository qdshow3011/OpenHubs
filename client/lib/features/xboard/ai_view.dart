import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/providers/providers.dart';
import 'package:shtong/views/main_tabs/home_view.dart'
    show OpenHubsNetStatusStrip;
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ai_chat_view.dart';
import 'ai_common.dart';
import 'models.dart';
import 'balance_view.dart';
import 'state.dart';

export 'ai_models_view.dart'
    show
        aiOneClickConfig,
        aiOneClickTemplates,
        parseAiKeyExpiryDays,
        parseAiKeySubquota;

/// AI应用 page (v0.2.0 阶段2): a single ChatGPT-style conversation.
/// History lives in the left drawer, model trial / assistants / tools /
/// memory / data / access / appearance in its seven-group settings.
/// 应用推荐入口已取消（服务端清单保留）。
class XboardAiView extends ConsumerStatefulWidget {
  const XboardAiView({super.key});

  @override
  ConsumerState<XboardAiView> createState() => _XboardAiViewState();
}

class _XboardAiViewState extends ConsumerState<XboardAiView> {
  String? _loadError;

  @override
  void initState() {
    super.initState();
    unawaited(_init());
  }

  Future<void> _init() async {
    // 方案九第7项： cached overview paints first and input is usable
    // at once; connection prewarm and config sync run behind it.
    ref.read(xboardProvider.notifier).prewarmAiConnection();
    await ref.read(xboardProvider.notifier).init();
    if (!mounted || !ref.read(xboardProvider).authed) return;
    await _refresh();
  }

  Future<void> _refresh() async {
    try {
      if (ref.read(xboardProvider).aiLocked) {
        await ref
            .read(xboardProvider.notifier)
            .refreshBalance()
            .catchError((Object _) {});
      }
      await ref.read(xboardProvider.notifier).refreshAiOverview();
      if (mounted) setState(() => _loadError = null);
    } catch (e) {
      // With a cached overview the chat already works; a failed
      // background refresh must not banner over it.
      if (mounted && ref.read(xboardProvider).aiOverview == null) {
        setState(
          () =>
              _loadError = userFacingErrorMessage(e, context.appLocalizations),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(xboardProvider);
    // No title bar text (ChatGPT-style); the chat header carries the
    // drawer button, model name and voice entry.
    return aiSmallerText(
      context,
      SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const OpenHubsNetStatusStrip(),
            Expanded(
              child: NullStatusSwitcher(
          isLoading: !state.initialized,
                child: !state.authed
                    ? _loginFirst(context)
                    : _content(context, state),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _loginFirst(BuildContext context) {
    final l10n = context.appLocalizations;
    return ListView(
      padding: context.listInsets.page().copyWith(
        top: context.sectionsTopPadding,
        bottom: 20 + context.bottomInset,
      ),
      children: [
        generateSection(
          items: [
            DecorationListItem(
              leading: const GlyphIcon(AppGlyphs.sparkle),
              title: Text(l10n.aiLoginFirst),
              subtitle: Text(l10n.aiLoginFirstDesc),
            ),
            DecorationListItem(
              leading: const GlyphIcon(AppGlyphs.account),
              title: Text(l10n.aiGoAccount),
              onPressed: () {
                ref
                    .read(currentPageLabelProvider.notifier)
                    .toPage(PageLabel.mine);
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _content(BuildContext context, XboardState state) {
    final l10n = context.appLocalizations;
    if (state.aiLocked) return _trialLocked(context, state);
    final overview = state.aiOverview;
    if (overview == null) {
      return ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [
          generateSection(
            items: [
              if (_loadError != null)
                DecorationListItem(
                  leading: const GlyphIcon(AppGlyphs.warning),
                  title: Text(l10n.aiLoadFailed),
                  subtitle: Text(_loadError!),
                  onPressed: () => unawaited(_refresh()),
                )
              else
                DecorationListItem(title: Text(l10n.aiModels)),
            ],
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_loadError != null)
          generateSection(
            items: [
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.warning),
                title: Text(l10n.aiLoadFailed),
                subtitle: Text(_loadError!),
                onPressed: () => unawaited(_refresh()),
              ),
            ],
          ),
        if (state.accountStatus == 'insufficient_balance')
          generateSection(
            items: [
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.warning),
                title: Text(l10n.accountStatusInsufficient),
                subtitle: Text(
                  '${l10n.xboardBalance} '
                  '${formatCents(state.balanceCents ?? 0)}',
                ),
                widget: const XboardBalanceView(),
              ),
            ],
          ),
        Expanded(
          child: AiChatTab(overview: overview, onRefresh: _refresh),
        ),
      ],
    );
  }

  /// Trial period (plan3 item 4): the AI page itself, no chat UI and
  /// no trial interstitial; a small note says Token is locked, with a
  /// recharge entry. Recharging unlocks in place on return.
  Widget _trialLocked(BuildContext context, XboardState state) {
    return ListView(
      padding: context.listInsets.page().copyWith(
        top: context.sectionsTopPadding,
        bottom: 20 + context.bottomInset,
      ),
      children: [
        generateSection(
          items: [
            DecorationListItem(
              leading: const GlyphIcon(AppGlyphs.lock),
              title: Text(localizeZh('试用期 Token 功能锁定，充值后开通')),
              subtitle: Text(localizeZh('试用期仅 VPN；充值到账后 AI 对话与模型全部开通')),
            ),
            DecorationListItem(
              leading: const GlyphIcon(AppGlyphs.addCircle),
              title: Text(localizeZh('充值开通')),
              subtitle: Text(
                localizeZh(
                  '最低充值 ${formatCents(state.rechargeMinCents)}，'
                  '到账后 VPN 与 AI 全部开通',
                ),
              ),
              onPressed: () async {
                await BaseNavigator.push(context, const XboardBalanceView());
                if (mounted) await _refresh();
              },
            ),
          ],
        ),
      ],
    );
  }
}
