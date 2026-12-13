import 'dart:async';
import 'dart:math' as math;

import 'package:shtong/common/common.dart';
import 'package:shtong/features/form/form.dart';
import 'package:shtong/state.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models.dart';
import 'plans_view.dart';
import 'state.dart';

/// AI usage charts page (system settings entry). Charts are drawn with
/// CustomPaint on purpose: the app has no chart dependency, the three
/// shapes needed here (bars, two lines, a ring) are small, and a new
/// package would need version pinning against the pinned Flutter SDK.
class AiUsageView extends ConsumerStatefulWidget {
  const AiUsageView({super.key});

  @override
  ConsumerState<AiUsageView> createState() => _AiUsageViewState();
}

enum _UsageRange { days5, days30, month, custom }

class _AiUsageViewState extends ConsumerState<AiUsageView> {
  var _range = _UsageRange.days5;
  var _more = false;
  final _from = TextEditingController();
  final _to = TextEditingController();
  XboardAiUsageDetail? _detail;
  String? _error;
  var _loading = true;
  int? _selectedDay;

  int get _days => switch (_range) {
    _UsageRange.days5 => 5,
    _UsageRange.days30 => 30,
    _UsageRange.month => DateTime.now().day,
    _UsageRange.custom => 366,
  };

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(xboardProvider.notifier).init();
      if (!mounted) return;
      if (!ref.read(xboardProvider).authed) {
        setState(() {
          _loading = false;
          _error = context.appLocalizations.aiLoginFirst;
        });
        return;
      }
      final detail = await ref
          .read(xboardProvider.notifier)
          .aiUsageSummary(days: _days);
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _loading = false;
        _selectedDay = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = userFacingErrorMessage(e, context.appLocalizations);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    return Scaffold(
      title: l10n.aiSettingUsage,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: l10n.xboardRefresh,
          isLoading: _loading,
          onPressed: () => unawaited(_load()),
        ),
      ],
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              context.listInsets.margin,
              8,
              context.listInsets.margin,
              8,
            ),
            child: SegmentedControl<_UsageRange>(
              size: TonalButtonSize.section,
              stretches: true,
              segments: [
                (_UsageRange.days5, l10n.usageLast5Days),
                if (_more || _range != _UsageRange.days5) ...[
                  (_UsageRange.days30, l10n.aiUsageRange30),
                  (_UsageRange.month, l10n.aiUsageRangeMonth),
                  (_UsageRange.custom, l10n.usageRangeCustom),
                ],
              ],
              value: _range,
              onChanged: (range) {
                setState(() => _range = range);
                unawaited(_load());
              },
            ),
          ),
          if (!_more && _range == _UsageRange.days5)
            generateSection(
              items: [
                DecorationListItem(
                  leading: const GlyphIcon(AppGlyphs.moreCircle),
                  title: Text(l10n.usageMoreQuery),
                  onPressed: () => setState(() => _more = true),
                ),
              ],
            ),
          if (_range == _UsageRange.custom)
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: context.listInsets.margin,
              ),
              child: Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: FormRowTextField(
                      controller: _from,
                      hintText: '2026-01-01',
                      onFieldSubmitted: (_) => setState(() {}),
                    ),
                  ),
                  const Text('–'),
                  Expanded(
                    child: FormRowTextField(
                      controller: _to,
                      hintText: '2026-01-31',
                      onFieldSubmitted: (_) => setState(() {}),
                    ),
                  ),
                ],
              ),
            ),
          if (_detail != null)
            generateSection(
              items: [
                DecorationListItem(
                  leading: const GlyphIcon(AppGlyphs.export),
                  title: Text(l10n.usageExportCsv),
                  onPressed: () => unawaited(
                    dialogs.copy(
                      [
                        'date,prompt_tokens,completion_tokens,cost_cents',
                        for (final day in _visibleDaily(_detail!))
                          '${day.date},${day.promptTokens},'
                              '${day.completionTokens},${day.costCents}',
                      ].join('\n'),
                    ),
                  ),
                ),
              ],
            ),
          if (_error != null)
            generateSection(
              items: [
                DecorationListItem(
                  leading: const GlyphIcon(AppGlyphs.warning),
                  title: Text(l10n.aiUsageLoadFailed),
                  subtitle: Text(_error!),
                  onPressed: () => unawaited(_load()),
                ),
              ],
            )
          else if (_detail == null)
            generateSection(
              items: [DecorationListItem(title: Text(l10n.aiUsage))],
            )
          else
            ..._sections(context, _detail!),
        ],
      ),
    );
  }

  List<XboardAiUsageDay> _visibleDaily(XboardAiUsageDetail detail) {
    if (_range != _UsageRange.custom) return detail.daily;
    final from = DateTime.tryParse(_from.text.trim());
    final to = DateTime.tryParse(_to.text.trim());
    if (from == null || to == null) return detail.daily;
    return [
      for (final day in detail.daily)
        if (DateTime.tryParse(day.date) case final date?)
          if (!date.isBefore(from) && !date.isAfter(to)) day,
    ];
  }

  List<Widget> _sections(BuildContext context, XboardAiUsageDetail detail) {
    final l10n = context.appLocalizations;
    final quota = detail.quota;
    final selected =
        _selectedDay == null || _selectedDay! >= detail.daily.length
        ? null
        : _visibleDaily(detail)[_selectedDay!];
    return [
      _quotaSection(context, detail),
      generateSection(
        title: l10n.aiUsageDailyTrend,
        items: [
          DecorationListItem(
            title: Text(
              '${l10n.aiUsageTotalCost} '
              '${formatCnyCents(detail.totalCostCents)} · '
              '${detail.totalRequests} · '
              '${l10n.aiUsageTotalTokens} '
              '${detail.totalPromptTokens + detail.totalCompletionTokens}',
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                _DailyBars(
                  daily: _visibleDaily(detail),
                  selected: _selectedDay,
                  onSelect: (index) => setState(() => _selectedDay = index),
                ),
                const SizedBox(height: 6),
                Text(
                  selected == null
                      ? (_visibleDaily(detail).isEmpty
                            ? l10n.aiUsageNoData
                            : '${detail.from} – ${detail.to}')
                      : l10n.aiUsageDayDetail(
                          selected.date,
                          formatCnyCents(selected.costCents),
                          selected.requests.toString(),
                          selected.totalTokens.toString(),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
      generateSection(
        title: l10n.aiUsageByModelShare,
        items: [
          if (detail.byModel.isEmpty)
            DecorationListItem(title: Text(l10n.aiUsageNoData)),
          for (final slice in detail.byModel)
            _shareRow(
              context,
              label: slice.label.isEmpty ? slice.key : slice.label,
              slice: slice,
            ),
        ],
      ),
      generateSection(
        title: l10n.aiUsageBySource,
        items: [
          for (final slice in detail.bySource)
            _shareRow(
              context,
              label: slice.key == 'chat'
                  ? l10n.aiUsageSourceChat
                  : l10n.aiUsageSourceKey,
              slice: slice,
            ),
        ],
      ),
      generateSection(
        title: l10n.aiUsageTokenTrend,
        items: [
          DecorationListItem(
            title: Text(
              '${l10n.aiUsageInputTokens} ${detail.totalPromptTokens} · '
              '${l10n.aiUsageOutputTokens} ${detail.totalCompletionTokens}',
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                _TokenLines(daily: detail.daily),
                const SizedBox(height: 6),
                Text(
                  '— ${l10n.aiUsageInputTokens}   '
                  '— ${l10n.aiUsageOutputTokens}',
                ),
              ],
            ),
          ),
        ],
      ),
      generateSection(
        title: l10n.aiUsageForecast,
        items: [
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.clock),
            title: Text(
              detail.forecastDays == null
                  ? l10n.aiUsageForecastNone
                  : l10n.aiUsageForecastDays(
                      formatCnyCents(detail.forecastAvgDailyCents),
                      detail.forecastDays.toString(),
                      detail.forecastExhaustDate ?? '',
                    ),
            ),
            subtitle: quota.periodEnd > 0
                ? Text(
                    l10n.aiUsagePeriodEnd(
                      DateTime.fromMillisecondsSinceEpoch(
                        quota.periodEnd * 1000,
                      ).show,
                    ),
                  )
                : null,
          ),
        ],
      ),
      generateSection(
        title: l10n.aiUsageMonthCompare,
        items: [
          DecorationListItem(
            title: Text('${l10n.aiUsageThisMonth} (${detail.thisMonth.month})'),
            trailing: Text(formatCnyCents(detail.thisMonth.costCents)),
          ),
          DecorationListItem(
            title: Text(
              '${l10n.aiUsageLastMonthSame} '
              '(${detail.lastMonthSamePeriod.month})',
            ),
            trailing: Text(
              formatCnyCents(detail.lastMonthSamePeriod.costCents),
            ),
          ),
          DecorationListItem(
            title: Text(
              '${l10n.aiUsageLastMonthTotal} '
              '(${detail.lastMonthTotal.month})',
            ),
            trailing: Text(formatCnyCents(detail.lastMonthTotal.costCents)),
          ),
          if (detail.monthChangePercent != null)
            DecorationListItem(
              title: Text(
                l10n.aiUsageMonthChange(
                  '${detail.monthChangePercent! >= 0 ? '+' : ''}'
                  '${detail.monthChangePercent!.toStringAsFixed(1)}',
                ),
              ),
            ),
        ],
      ),
    ];
  }

  Widget _quotaSection(BuildContext context, XboardAiUsageDetail detail) {
    final l10n = context.appLocalizations;
    final quota = detail.quota;
    if (!quota.active && quota.totalCents <= 0) {
      return generateSection(
        title: l10n.aiUsageQuotaOverview,
        items: [
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.sparkle),
            title: Text(l10n.aiNoEntitlement),
            subtitle: Text(l10n.aiNoEntitlementDesc),
          ),
          ListItem.open(
            leading: const GlyphIcon(AppGlyphs.sparkle),
            title: Text(l10n.aiViewPlans),
            widget: const XboardPlansView(aiOnly: true),
          ),
        ],
      );
    }
    final color = switch (quota.alertLevel) {
      'critical' => context.colorScheme.error,
      'warning' => context.colorScheme.warning,
      _ => context.colorScheme.primary,
    };
    return generateSection(
      title: l10n.aiUsageQuotaOverview,
      items: [
        DecorationListItem(
          title: Text(quota.planName ?? l10n.aiQuota),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              Row(
                children: [
                  SizedBox(
                    width: 92,
                    height: 92,
                    child: CustomPaint(
                      painter: _QuotaRingPainter(
                        fraction: quota.usedFraction,
                        color: color,
                        track: context.colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.18,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          '${quota.usedPercent.toStringAsFixed(0)}%',
                          style: AppTextStyle.headline.of(context),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${l10n.aiUsageRemaining} '
                          '${formatCnyCents(quota.remainingCents)}'
                          ' / ${formatCnyCents(quota.totalCents)}',
                          style: AppTextStyle.callout.of(
                            context,
                            emphasized: true,
                          ),
                        ),
                        Text(
                          '${l10n.aiUsed} '
                          '${formatCnyCents(quota.totalUsedCents)} · '
                          '${l10n.aiUsageUsedPercent(quota.usedPercent.toStringAsFixed(1))}',
                        ),
                        if (quota.reservedCents > 0)
                          Text(
                            '${l10n.aiReserved} '
                            '${formatCnyCents(quota.reservedCents)}',
                          ),
                        if (quota.addonTotalCents > 0)
                          Text(
                            l10n.aiUsageAddonRemaining(
                              formatCnyCents(quota.addonRemainingCents),
                            ),
                          ),
                        if (quota.addonExpiresAt > 0)
                          Text(
                            l10n.aiUsageAddonExpires(
                              DateTime.fromMillisecondsSinceEpoch(
                                quota.addonExpiresAt * 1000,
                              ).show,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                minHeight: 6,
                value: quota.usedFraction,
                backgroundColor: context.colorScheme.primary.opacity15,
              ),
              if (quota.alertLevel != 'normal') ...[
                const SizedBox(height: 6),
                Text(
                  quota.alertLevel == 'critical'
                      ? l10n.aiQuotaWarning95
                      : l10n.aiQuotaWarning80,
                  style: AppTextStyle.footnote
                      .of(context)
                      .copyWith(color: color),
                ),
              ],
            ],
          ),
        ),
        ListItem.open(
          leading: const GlyphIcon(AppGlyphs.sparkle),
          title: Text(l10n.aiBuyOverage),
          widget: const XboardPlansView(aiOnly: true),
        ),
      ],
    );
  }

  Widget _shareRow(
    BuildContext context, {
    required String label,
    required XboardAiUsageSlice slice,
  }) {
    return DecorationListItem(
      title: Text(label),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          ClipRSuperellipse(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 8,
              child: Stack(
                children: [
                  Container(
                    color: context.colorScheme.onSurfaceVariant.withValues(
                      alpha: 0.15,
                    ),
                  ),
                  FractionallySizedBox(
                    widthFactor: (slice.sharePercent / 100)
                        .clamp(0.0, 1.0)
                        .toDouble(),
                    child: Container(color: context.colorScheme.primary),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${formatCnyCents(slice.costCents)} · '
            '${slice.sharePercent.toStringAsFixed(1)}% · '
            '${slice.requests}',
          ),
        ],
      ),
    );
  }
}

class _QuotaRingPainter extends CustomPainter {
  const _QuotaRingPainter({
    required this.fraction,
    required this.color,
    required this.track,
  });

  final double fraction;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final stroke = size.shortestSide * 0.11;
    final arcRect = rect.deflate(stroke / 2 + 1);
    final trackPaint = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(arcRect, 0, math.pi * 2, false, trackPaint);
    if (fraction <= 0) return;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      arcRect,
      -math.pi / 2,
      math.pi * 2 * fraction.clamp(0.0, 1.0),
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(_QuotaRingPainter oldDelegate) =>
      fraction != oldDelegate.fraction ||
      color != oldDelegate.color ||
      track != oldDelegate.track;
}

class _DailyBars extends StatelessWidget {
  const _DailyBars({
    required this.daily,
    required this.selected,
    required this.onSelect,
  });

  final List<XboardAiUsageDay> daily;
  final int? selected;
  final void Function(int index) onSelect;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return GestureDetector(
          onTapDown: (details) {
            if (daily.isEmpty) return;
            final slot = constraints.maxWidth / daily.length;
            final index = (details.localPosition.dx / slot).floor().clamp(
              0,
              daily.length - 1,
            );
            onSelect(index);
          },
          child: SizedBox(
            height: 140,
            width: double.infinity,
            child: CustomPaint(
              painter: _DailyBarsPainter(
                daily: daily,
                selected: selected,
                color: context.colorScheme.primary,
                selectedColor: context.colorScheme.tertiary,
                baseline: context.colorScheme.onSurfaceVariant.withValues(
                  alpha: 0.4,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DailyBarsPainter extends CustomPainter {
  const _DailyBarsPainter({
    required this.daily,
    required this.selected,
    required this.color,
    required this.selectedColor,
    required this.baseline,
  });

  final List<XboardAiUsageDay> daily;
  final int? selected;
  final Color color;
  final Color selectedColor;
  final Color baseline;

  @override
  void paint(Canvas canvas, Size size) {
    final basePaint = Paint()
      ..color = baseline
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, size.height - 1),
      Offset(size.width, size.height - 1),
      basePaint,
    );
    if (daily.isEmpty) return;
    final maxCost = daily.fold<int>(
      0,
      (max, day) => math.max(max, day.costCents),
    );
    final slot = size.width / daily.length;
    final barWidth = math.max(2.0, slot * 0.62);
    for (final (index, day) in daily.indexed) {
      final height = maxCost <= 0
          ? 2.0
          : math.max(2.0, (size.height - 8) * day.costCents / maxCost);
      final left = index * slot + (slot - barWidth) / 2;
      final rect = Rect.fromLTWH(
        left,
        size.height - 1 - height,
        barWidth,
        height,
      );
      final paint = Paint()..color = index == selected ? selectedColor : color;
      canvas.drawRSuperellipse(
        RSuperellipse.fromRectAndRadius(rect, const Radius.circular(3)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DailyBarsPainter oldDelegate) =>
      daily != oldDelegate.daily || selected != oldDelegate.selected;
}

class _TokenLines extends StatelessWidget {
  const _TokenLines({required this.daily});

  final List<XboardAiUsageDay> daily;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 120,
      width: double.infinity,
      child: CustomPaint(
        painter: _TokenLinesPainter(
          daily: daily,
          inputColor: context.colorScheme.primary,
          outputColor: context.colorScheme.tertiary,
          baseline: context.colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
        ),
      ),
    );
  }
}

class _TokenLinesPainter extends CustomPainter {
  const _TokenLinesPainter({
    required this.daily,
    required this.inputColor,
    required this.outputColor,
    required this.baseline,
  });

  final List<XboardAiUsageDay> daily;
  final Color inputColor;
  final Color outputColor;
  final Color baseline;

  @override
  void paint(Canvas canvas, Size size) {
    final basePaint = Paint()
      ..color = baseline
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, size.height - 1),
      Offset(size.width, size.height - 1),
      basePaint,
    );
    if (daily.length < 2) return;
    final maxTokens = daily.fold<int>(
      0,
      (max, day) =>
          math.max(max, math.max(day.promptTokens, day.completionTokens)),
    );
    if (maxTokens <= 0) return;
    void drawLine(int Function(XboardAiUsageDay) value, Color color) {
      final path = Path();
      for (final (index, day) in daily.indexed) {
        final x = size.width * index / (daily.length - 1);
        final y = size.height - 4 - (size.height - 12) * value(day) / maxTokens;
        if (index == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round,
      );
    }

    drawLine((day) => day.promptTokens, inputColor);
    drawLine((day) => day.completionTokens, outputColor);
  }

  @override
  bool shouldRepaint(_TokenLinesPainter oldDelegate) =>
      daily != oldDelegate.daily;
}
