import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models.dart';
import 'state.dart';

/// Billing (v0.2.2): balance ledger only — recharges, pay-as-you-go
/// charges and invite rewards. Plan orders are discontinued.
class XboardBillingView extends ConsumerStatefulWidget {
  const XboardBillingView({super.key});

  @override
  ConsumerState<XboardBillingView> createState() => _XboardBillingViewState();
}

class _XboardBillingViewState extends ConsumerState<XboardBillingView> {
  var _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      await ref.read(xboardProvider.notifier).init();
      if (ref.read(xboardProvider).authed) {
        await ref.read(xboardProvider.notifier).refreshBalance();
      }
      if (mounted) setState(() => _error = null);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = userFacingErrorMessage(e, context.appLocalizations),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final state = ref.watch(xboardProvider);
    final logs = state.balanceInfo?.logs ?? const <XboardBalanceLog>[];
    // Content text one point below the list defaults; the section
    // header keeps its size.
    final contentTitle = AppTextStyle.callout
        .of(context)
        .copyWith(color: context.colorScheme.onSurface);
    final contentSubtitle = AppTextStyle.custom(
      context,
      size: 14,
      leading: 19,
    ).copyWith(color: context.colorScheme.onSurfaceVariant);
    final contentTrailing = AppTextStyle.custom(
      context,
      size: 10,
      leading: 12,
      weight: FontWeight.w600,
    ).copyWith(color: context.colorScheme.onSurfaceVariant);
    return Scaffold(
      title: l10n.mineBilling,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: l10n.xboardRefresh,
          onPressed: () => unawaited(_load()),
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
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.addCircle),
                title: Text(l10n.xboardBalance, style: contentTitle),
                trailing: Text(
                  state.balanceCents == null
                      ? '-'
                      : formatCents(state.balanceCents!),
                  style: contentTrailing,
                ),
              ),
            ],
          ),
          generateSection(
            title: l10n.mineBilling,
            items: [
              if (_error != null)
                DecorationListItem(
                  leading: const GlyphIcon(AppGlyphs.warning),
                  title: Text(_error!, style: contentTitle),
                  onPressed: () => unawaited(_load()),
                )
              else if (_loading && logs.isEmpty)
                DecorationListItem(
                  title: Text(l10n.loading, style: contentTitle),
                )
              else if (logs.isEmpty)
                DecorationListItem(
                  title: Text(l10n.xboardBalanceLogsEmpty, style: contentTitle),
                ),
              for (final log in logs)
                DecorationListItem(
                  leading: GlyphIcon(
                    log.amount >= 0 ? AppGlyphs.addCircle : AppGlyphs.exchanges,
                  ),
                  title: Text(
                    log.remark.isNotEmpty
                        ? log.remark
                        : (log.type.isEmpty ? l10n.mineBilling : log.type),
                    style: contentTitle,
                  ),
                  subtitle: Text(
                    [
                      if (log.createdAt > 0)
                        DateTime.fromMillisecondsSinceEpoch(
                          log.createdAt * 1000,
                        ).show,
                      if (log.tradeNo.isNotEmpty) log.tradeNo,
                      '${l10n.xboardBalance} ${formatCents(log.balanceAfter)}',
                    ].join(' · '),
                    style: contentSubtitle,
                  ),
                  trailing: Text(
                    formatSignedCents(log.amount),
                    style: contentTrailing,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
