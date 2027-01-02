import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'balance_view.dart';
import 'models.dart';
import 'state.dart';

/// One ledger row as the reward centre shows it: asset, signed
/// delta and the server remark (source label included there).
String rewardLedgerLine(Map<String, Object?> entry) {
  final kind = xboardAsString(entry['kind']) == 'gb' ? '流量账' : '天数账';
  final unit = xboardAsString(entry['kind']) == 'gb' ? 'GB' : '天';
  final delta = entry['delta'];
  final signed = delta is num && delta > 0 ? '+$delta' : '$delta';
  return '$kind $signed$unit · ${xboardAsString(entry['remark'])}';
}

/// Subscription plan card line (v0.2.42 annual billing):
/// `标准套餐 年费 ¥456 · 每月 100GB`. Monthly equivalent and
/// overage ride in the card subtitle.
String subscriptionPlanLine(Map<String, Object?> plan) {
  final annual = xboardAsInt(plan['annual_cents']) > 0
      ? xboardAsInt(plan['annual_cents'])
      : xboardAsInt(plan['monthly_cents']) * 12;
  final quota = xboardAsInt(plan['quota_gb']);
  return '${xboardAsString(plan['name'])}套餐 年费 ${formatCentsTrim(annual)}'
      ' · 每月 ${quota}GB';
}

/// Upgrade difference by remaining days, same formula as the
/// server: (new annual - old annual) * remaining days / 365.
int subscriptionUpgradeDiffCents({
  required int oldAnnualCents,
  required int newAnnualCents,
  required int expiresAtEpochSeconds,
  DateTime? now,
}) {
  final at = now ?? DateTime.now();
  final remainingSeconds =
      expiresAtEpochSeconds - at.millisecondsSinceEpoch ~/ 1000;
  if (remainingSeconds <= 0 || newAnnualCents <= oldAnnualCents) return 0;
  return ((newAnnualCents - oldAnnualCents) * remainingSeconds / 86400 / 365)
      .round();
}

/// Bottom main-button label for the three subscription states:
/// open (no subscription), upgrade now, downgrade at renewal.
String subscriptionMainButtonLabel({
  required bool hasSubscription,
  required Map<String, Object?>? selectedPlan,
  required int currentAnnualCents,
  required int upgradeDiffCents,
}) {
  if (selectedPlan == null) {
    return hasSubscription ? '选择要变更的套餐' : '选择套餐';
  }
  final name = xboardAsString(selectedPlan['name']);
  final annual = xboardAsInt(selectedPlan['annual_cents']) > 0
      ? xboardAsInt(selectedPlan['annual_cents'])
      : xboardAsInt(selectedPlan['monthly_cents']) * 12;
  if (!hasSubscription) return '开通$name套餐 · 年费 ${formatCentsTrim(annual)}';
  if (annual > currentAnnualCents) {
    return '升到$name套餐 · 补差价 ${formatCents(upgradeDiffCents)}';
  }
  return '续订时降为$name套餐';
}

/// ¥38.00 -> ¥38; fractional amounts keep their fen.
String formatCentsTrim(int cents) {
  final text = formatCents(cents);
  return text.endsWith('.00') ? text.substring(0, text.length - 3) : text;
}

List<Map<String, Object?>> _mapList(Object? value) => [
  for (final item in (value as List? ?? const [])) ?xboardAsMap(item),
];

String _dateOfEpoch(Object? value) {
  final seconds = xboardAsNullableInt(value);
  if (seconds == null || seconds <= 0) return '';
  final date = DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
  return '${date.year}-${date.month.toString().padLeft(2, '0')}'
      '-${date.day.toString().padLeft(2, '0')}';
}

/// 我的—奖励中心 (v0.2.40): one ledger, two assets （赠送天数 +
/// 赠送流量）, streak and invite progress, manual day activation,
/// notices and ledger. OpenHubs is a long-term beta product, so
/// there is no beta start/end to show (server sends null).
class RewardCenterView extends ConsumerStatefulWidget {
  const RewardCenterView({super.key});

  @override
  ConsumerState<RewardCenterView> createState() => _RewardCenterViewState();
}

class _RewardCenterViewState extends ConsumerState<RewardCenterView> {
  Map<String, Object?>? _overview;
  String? _error;
  var _activating = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final overview = await ref.read(xboardProvider.notifier).rewardOverview();
      if (!mounted) return;
      setState(() {
        _overview = overview;
        _error = null;
      });
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = userFacingErrorMessage(e, context.appLocalizations),
        );
      }
    }
  }

  Future<void> _activateDays() async {
    setState(() => _activating = true);
    try {
      final result = await ref
          .read(xboardProvider.notifier)
          .rewardActivateDays(null);
      if (!mounted) return;
      final message = xboardAsString(result['message']);
      dialogs.showBanner(localizeZh(message.isEmpty ? '赠送天数已激活' : message));
      await _load();
    } catch (e) {
      if (mounted) {
        dialogs.showBanner(
          userFacingErrorMessage(e, context.appLocalizations),
          level: BannerLevel.error,
        );
      }
    } finally {
      if (mounted) setState(() => _activating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _overview;
    return Scaffold(
      title: localizeZh('奖励中心'),
      body: ListTextScope(
        scale: ListTextScale.compact,
        child: ListView(
          padding: context.listInsets.page().copyWith(
            top: context.sectionsTopPadding,
            bottom: 20 + context.bottomInset,
          ),
          children: [
            if (_error != null)
              generateSection(
                items: [
                  DecorationListItem(
                    leading: const GlyphIcon(AppGlyphs.warning),
                    title: Text(_error!),
                    subtitle: Text(localizeZh('点按重试')),
                    onPressed: () => unawaited(_load()),
                  ),
                ],
              )
            else if (d == null)
              generateSection(
                items: [DecorationListItem(title: Text(localizeZh('加载中…')))],
              )
            else ...[
              generateSection(
                title: localizeZh('奖励长期有效'),
                items: [
                  DecorationListItem(
                    leading: const GlyphIcon(AppGlyphs.info),
                    title: Text(localizeZh('赠送天数与流量不可提现、不可转让')),
                    subtitle: Text(
                      localizeZh(
                        xboardAsString(d['feedback_notice']).isEmpty
                            ? '有问题请走帮助—工单'
                            : xboardAsString(d['feedback_notice']),
                      ),
                    ),
                  ),
                  for (final notice in _mapList(d['notices']))
                    DecorationListItem(
                      leading: const GlyphIcon(AppGlyphs.info),
                      title: Text(localizeZh(xboardAsString(notice['title']))),
                      subtitle: Text(
                        localizeZh(xboardAsString(notice['body'])),
                      ),
                    ),
                ],
              ),
              generateSection(
                title: localizeZh('赠送天数与流量'),
                items: [
                  DecorationListItem(
                    leading: const GlyphIcon(AppGlyphs.addCircle),
                    // Numbers keep the regular size (v0.2.41): only
                    // the words around them shrink one point.
                    title: Text(
                      localizeZh(
                        '剩余 ${xboardAsInt(d['remaining_days'])}天'
                        ' / ${d['remaining_gb']}GB',
                      ),
                      style: AppTextStyle.body.of(context),
                    ),
                    subtitle: Text(
                      localizeZh(
                        '累计已获 +${xboardAsInt(d['granted_days'])}天'
                        ' +${xboardAsInt(d['granted_gb'])}GB'
                        '${xboardAsString(d['gb_nearest_expiry']).isEmpty ? '' : '；流量最近到期 ${xboardAsString(d['gb_nearest_expiry'])}'}'
                        '${xboardAsString(d['days_nearest_expiry']).isEmpty ? '' : '；天数最近到期 ${xboardAsString(d['days_nearest_expiry'])}'}',
                      ),
                    ),
                  ),
                  if (xboardAsInt(d['stock_gift_balance_cents']) > 0)
                    DecorationListItem(
                      leading: const GlyphIcon(AppGlyphs.exchanges),
                      title: Text(
                        localizeZh(
                          xboardAsString(d['stock_gift_balance_label']).isEmpty
                              ? '存量赠送余额（兑现中）'
                              : xboardAsString(d['stock_gift_balance_label']),
                        ),
                      ),
                      trailing: Text(
                        formatCents(xboardAsInt(d['stock_gift_balance_cents'])),
                      ),
                    ),
                  DecorationListItem(
                    leading: const GlyphIcon(AppGlyphs.clock),
                    title: Text(localizeZh(_activating ? '激活中…' : '手动激活赠送天数')),
                    subtitle: Text(localizeZh('天数可激活试用，或顺延订阅')),
                    onPressed:
                        _activating || xboardAsInt(d['remaining_days']) <= 0
                        ? null
                        : () => unawaited(_activateDays()),
                  ),
                ],
              ),
              generateSection(
                title: localizeZh('进度'),
                items: [
                  DecorationListItem(
                    leading: const GlyphIcon(AppGlyphs.link),
                    title: Text(
                      localizeZh(
                        xboardAsString(d['invite_progress']).isNotEmpty
                            ? xboardAsString(d['invite_progress'])
                            : '邀请激活 ${xboardAsInt(d['invited_count'])}/20 人',
                      ),
                    ),
                    subtitle: Text(
                      localizeZh(
                        xboardAsString(d['invite_limit_notice']).isNotEmpty
                            ? xboardAsString(d['invite_limit_notice'])
                            : '终身累计上限 20 人；邀好友首连，双方各送 5GB；'
                                  '好友用起来，双方各送 7 天+10GB；充值不分成',
                      ),
                    ),
                  ),
                  DecorationListItem(
                    leading: const GlyphIcon(AppGlyphs.copy),
                    title: Text(
                      localizeZh('邀请链接 ${xboardAsString(d['invite_link'])}'),
                    ),
                    subtitle: Text(
                      localizeZh(
                        '邀请码 ${xboardAsString(d['invite_code'])}，点按复制链接',
                      ),
                    ),
                    onPressed: () {
                      unawaited(dialogs.copy(xboardAsString(d['invite_link'])));
                    },
                  ),
                  DecorationListItem(
                    leading: const GlyphIcon(AppGlyphs.info),
                    title: Text(localizeZh('消耗顺序')),
                    subtitle: Text(
                      localizeZh(
                        xboardAsString(d['consume_order']).isNotEmpty
                            ? xboardAsString(d['consume_order'])
                            : '先用赠送，再用订阅额度，超出扣余额',
                      ),
                    ),
                  ),
                ],
              ),
              generateSection(
                title: localizeZh('奖励账本流水'),
                items: [
                  if (_mapList(d['ledger']).isEmpty)
                    DecorationListItem(title: Text(localizeZh('暂无流水'))),
                  for (final entry in _mapList(d['ledger']))
                    DecorationListItem(
                      title: Text(localizeZh(rewardLedgerLine(entry))),
                      subtitle: _dateOfEpoch(entry['created_at']).isEmpty
                          ? null
                          : Text(_dateOfEpoch(entry['created_at'])),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// Subscription content text one point below the list defaults
// (title 17, subtitle 15, trailing 11); section headers keep
// their size. The reward centre above is unchanged.
TextStyle _subscriptionTitleStyle(BuildContext context) => AppTextStyle.callout
    .of(context)
    .copyWith(color: context.colorScheme.onSurface);

TextStyle _subscriptionSubtitleStyle(BuildContext context) =>
    AppTextStyle.custom(
      context,
      size: 14,
      leading: 19,
    ).copyWith(color: context.colorScheme.onSurfaceVariant);

TextStyle _subscriptionTrailingStyle(BuildContext context) =>
    AppTextStyle.custom(
      context,
      size: 10,
      leading: 12,
      weight: FontWeight.w600,
    ).copyWith(color: context.colorScheme.onSurfaceVariant);

/// 我的—订阅 (v0.2.42): annual subscription billed once a year
/// from the fund balance. Plan cards plus a fixed bottom main
/// button; upgrade applies now with a remaining-days difference
/// confirmed before charging, downgrade applies at renewal and
/// can be undone, cancel refunds by the published rule.
class SubscriptionView extends ConsumerStatefulWidget {
  const SubscriptionView({super.key});

  @override
  ConsumerState<SubscriptionView> createState() => _SubscriptionViewState();
}

class _SubscriptionViewState extends ConsumerState<SubscriptionView> {
  Map<String, Object?>? _overview;
  String? _error;
  var _busy = false;
  var _confirmed = false;
  String? _selectedPlan;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final overview = await ref
          .read(xboardProvider.notifier)
          .subscriptionOverview();
      if (!mounted) return;
      setState(() {
        _overview = overview;
        _error = null;
      });
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = userFacingErrorMessage(e, context.appLocalizations),
        );
      }
    }
  }

  Future<void> _run(Future<Map<String, Object?>> Function() action) async {
    setState(() => _busy = true);
    try {
      final result = await action();
      if (!mounted) return;
      final message = xboardAsString(result['message']);
      dialogs.showBanner(localizeZh(message.isEmpty ? '已完成' : message));
      await ref
          .read(xboardProvider.notifier)
          .refreshBillingState()
          .catchError((Object _) {});
      await _load();
    } catch (e) {
      if (mounted) {
        dialogs.showBanner(
          userFacingErrorMessage(e, context.appLocalizations),
          level: BannerLevel.error,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(String message, {String confirmText = '确认'}) async {
    final ok = await dialogs.showMessage(
      message: TextSpan(text: localizeZh(message)),
      confirmText: localizeZh(confirmText),
    );
    return ok == true;
  }

  int _annualOf(Map<String, Object?> plan) =>
      xboardAsInt(plan['annual_cents']) > 0
      ? xboardAsInt(plan['annual_cents'])
      : xboardAsInt(plan['monthly_cents']) * 12;

  Widget _planCard(
    BuildContext context, {
    required Map<String, Object?> plan,
    required bool selected,
    required bool current,
    required bool enabled,
  }) {
    final colorScheme = context.colorScheme;
    final monthly = xboardAsInt(plan['monthly_cents']);
    final quota = xboardAsInt(plan['quota_gb']);
    final overageRaw = xboardAsInt(plan['overage_cents_per_gb']);
    final overage = overageRaw > 0 ? overageRaw : 80;
    final perGb = quota > 0 ? monthly / 100 / quota : 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: GestureDetector(
        onTap: enabled && !current
            ? () => setState(() => _selectedPlan = xboardAsString(plan['code']))
            : null,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: ShapeDecoration(
            color: selected
                ? colorScheme.primaryContainer
                : colorScheme.surfaceContainerLow,
            shape: AppShape.all(16).copyWith(
              side: BorderSide(
                color: selected ? colorScheme.primary : colorScheme.outline,
                width: selected ? 2 : 1,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      localizeZh(
                        '${xboardAsString(plan['name'])}套餐'
                        '${xboardAsString(plan['code']) == 'standard' ? ' · 主推' : ''}'
                        '${current ? ' · 当前套餐' : ''}',
                      ),
                      style: AppTextStyle.custom(
                        context,
                        size: 19,
                        leading: 24,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    localizeZh('年费 ${formatCentsTrim(_annualOf(plan))}'),
                    style: AppTextStyle.custom(
                      context,
                      size: 19,
                      leading: 24,
                      weight: FontWeight.w600,
                    ),
                  ),
                  if (selected && !current) ...[
                    const SizedBox(width: 8),
                    const GlyphIcon(AppGlyphs.checkCircle),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Text(
                localizeZh(
                  '每月 ${quota}GB · 月均 ${formatCentsTrim(monthly)}'
                  '（约 ¥${perGb.toStringAsFixed(2)}/GB）'
                  ' · 超额 ${formatCents(overage)}/GB',
                ),
                style: AppTextStyle.custom(
                  context,
                  size: 12,
                  leading: 17,
                ).copyWith(color: colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = _overview;
    final entryOpen = d?['entry_open'] == true;
    final subscription = d == null ? null : xboardAsMap(d['subscription']);
    final billing = d == null ? null : xboardAsMap(d['billing_state']);
    final billingLines = billing == null
        ? const <String, Object?>{}
        : xboardAsMap(billing['lines']) ?? const {};
    final plans = d == null
        ? const <Map<String, Object?>>[]
        : _mapList(d['plans']);
    final balance = d == null ? 0 : xboardAsInt(d['balance_cents']);
    Map<String, Object?>? selected;
    for (final plan in plans) {
      if (xboardAsString(plan['code']) == _selectedPlan) selected = plan;
    }
    final currentAnnual = subscription == null
        ? 0
        : xboardAsInt(subscription['annual_cents']) > 0
        ? xboardAsInt(subscription['annual_cents'])
        : xboardAsInt(subscription['locked_monthly_cents']) * 12;
    final isUpgrade =
        subscription != null &&
        selected != null &&
        _annualOf(selected) > currentAnnual;
    final upgradeDiff = isUpgrade
        ? subscriptionUpgradeDiffCents(
            oldAnnualCents: currentAnnual,
            newAnnualCents: _annualOf(selected),
            expiresAtEpochSeconds: xboardAsInt(subscription['expires_at']),
          )
        : 0;
    final needed = selected == null
        ? 0
        : subscription == null
        ? _annualOf(selected)
        : isUpgrade
        ? upgradeDiff
        : 0;
    final shortfall = needed > balance ? needed - balance : 0;
    final mainLabel = subscriptionMainButtonLabel(
      hasSubscription: subscription != null,
      selectedPlan: selected,
      currentAnnualCents: currentAnnual,
      upgradeDiffCents: upgradeDiff,
    );
    final mainReason = !entryOpen
        ? '订阅暂未开通'
        : selected == null
        ? '先选择套餐'
        : shortfall > 0
        ? '余额还差 ${formatCents(shortfall)}，请按年费档充值 ¥240/¥456/¥840 后再继续'
        : !_confirmed && subscription == null
        ? '先勾选确认年费与规则'
        : null;
    final mainEnabled =
        entryOpen &&
        !_busy &&
        selected != null &&
        shortfall == 0 &&
        (subscription != null || _confirmed);

    Future<void> onMain() async {
      final plan = selected!;
      final code = xboardAsString(plan['code']);
      final name = xboardAsString(plan['name']);
      if (subscription == null) {
        final ok = await _confirm(
          '开通$name套餐将从资金余额一次性扣年费 '
          '${formatCents(_annualOf(plan))}，生效 12 个月，每月 '
          '${xboardAsInt(plan['quota_gb'])}GB 对日刷新不结转，'
          '超额 ¥0.80/GB，自动续订默认关。确认开通？',
          confirmText: '确认开通',
        );
        if (!ok) return;
        await _run(
          () => ref
              .read(xboardProvider.notifier)
              .subscriptionOpen(code, confirmed: true),
        );
      } else if (isUpgrade) {
        final ok = await _confirm(
          '升到$name套餐立即生效：按剩余天数补差价 '
          '${formatCents(upgradeDiff)}，确认后从资金余额扣除；'
          '本月额度按新档刷新（已用保留），到期日 '
          '${_dateOfEpoch(subscription['expires_at'])} 不变。确认升档？',
          confirmText: '确认补差价',
        );
        if (!ok) return;
        await _run(
          () => ref
              .read(xboardProvider.notifier)
              .subscriptionChangePlan(code, confirmed: true),
        );
      } else {
        final ok = await _confirm(
          '降为$name套餐将于续订时 '
          '（${_dateOfEpoch(subscription['expires_at'])}）生效，'
          '年费 ${formatCentsTrim(_annualOf(plan))}，每月 '
          '${xboardAsInt(plan['quota_gb'])}GB；本期额度不变、'
          '不退差价，可撤销预约。确认预约降档？',
          confirmText: '确认降档',
        );
        if (!ok) return;
        await _run(
          () => ref
              .read(xboardProvider.notifier)
              .subscriptionChangePlan(code, confirmed: true),
        );
      }
    }

    final pending = subscription == null
        ? null
        : xboardAsMap(subscription['pending_plan']);
    final quota = subscription == null
        ? 0
        : xboardAsInt(subscription['locked_quota_gb']);
    final usedGb = subscription?['quota_used_gb'];
    final used = usedGb is num ? usedGb.toDouble() : 0.0;

    return Scaffold(
      title: localizeZh('订阅'),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: context.listInsets.page().copyWith(
                top: context.sectionsTopPadding,
                bottom: 20,
              ),
              children: [
                if (_error != null)
                  generateSection(
                    items: [
                      DecorationListItem(
                        leading: const GlyphIcon(AppGlyphs.warning),
                        title: Text(
                          _error!,
                          style: _subscriptionTitleStyle(context),
                        ),
                        subtitle: Text(
                          localizeZh('点按重试'),
                          style: _subscriptionSubtitleStyle(context),
                        ),
                        onPressed: () => unawaited(_load()),
                      ),
                    ],
                  )
                else if (d == null)
                  generateSection(
                    items: [
                      DecorationListItem(
                        title: Text(
                          localizeZh('加载中…'),
                          style: _subscriptionTitleStyle(context),
                        ),
                      ),
                    ],
                  )
                else ...[
                  if (xboardAsString(billing?['expiry_banner']).isNotEmpty)
                    generateSection(
                      items: [
                        DecorationListItem(
                          leading: const GlyphIcon(AppGlyphs.warning),
                          title: Text(
                            localizeZh(
                              xboardAsString(billing?['expiry_banner']),
                            ),
                            style: _subscriptionTitleStyle(context),
                          ),
                        ),
                      ],
                    ),
                  if (xboardAsString(billing?['expired_notice']).isNotEmpty)
                    generateSection(
                      items: [
                        DecorationListItem(
                          leading: const GlyphIcon(AppGlyphs.info),
                          title: Text(
                            localizeZh(
                              xboardAsString(billing?['expired_notice']),
                            ),
                            style: _subscriptionTitleStyle(context),
                          ),
                        ),
                      ],
                    ),
                  generateSection(
                    title: localizeZh('年订阅按年扣费'),
                    items: [
                      DecorationListItem(
                        leading: const GlyphIcon(AppGlyphs.info),
                        title: Text(
                          localizeZh(
                            entryOpen
                                ? '开通时从资金余额一次性扣年费，生效 12 个月；'
                                      '每月额度对日刷新不结转，自动续订默认关'
                                : '订阅待生效，尚未开放开通',
                          ),
                          style: _subscriptionTitleStyle(context),
                        ),
                        subtitle: Text(
                          localizeZh(
                            subscription == null
                                ? '不订阅按量 ¥0.95/GB；年费只扣资金余额，'
                                      '不向支付宝/微信代扣'
                                : xboardAsString(
                                    billingLines['subscription_subtitle'],
                                  ),
                          ),
                          style: _subscriptionSubtitleStyle(context),
                        ),
                      ),
                      DecorationListItem(
                        leading: const GlyphIcon(AppGlyphs.exchanges),
                        title: Text(
                          localizeZh('资金余额'),
                          style: _subscriptionTitleStyle(context),
                        ),
                        trailing: Text(
                          formatCents(balance),
                          style: _subscriptionTrailingStyle(context),
                        ),
                      ),
                      ListItem.open(
                        leading: const GlyphIcon(AppGlyphs.addCircle),
                        title: Text(
                          localizeZh('充值'),
                          style: _subscriptionTitleStyle(context),
                        ),
                        subtitle: Text(
                          localizeZh('按年费充值：¥240/¥456/¥840，标准档 ¥456 够一年'),
                          style: _subscriptionSubtitleStyle(context),
                        ),
                        widget: const XboardBalanceView(),
                      ),
                    ],
                  ),
                  if (subscription != null)
                    generateSection(
                      title: localizeZh('当前订阅'),
                      items: [
                        DecorationListItem(
                          leading: const GlyphIcon(AppGlyphs.checkCircle),
                          title: Text(
                            localizeZh(
                              '${xboardAsString(subscription['plan_name'])}套餐'
                              ' · 年费 ${formatCentsTrim(currentAnnual)}'
                              ' · 每月 ${quota}GB',
                            ),
                            style: _subscriptionTitleStyle(context),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                localizeZh(
                                  '本月已用 ${used}GB / ${quota}GB，'
                                  '本期剩 ${subscription['quota_remaining_gb']}GB；'
                                  '到期 ${_dateOfEpoch(subscription['expires_at'])}；'
                                  '超额 ¥0.80/GB'
                                  '${xboardAsString(subscription['billing_mode_label']).isEmpty ? '' : '；${xboardAsString(subscription['billing_mode_label'])}'}',
                                ),
                                style: _subscriptionSubtitleStyle(context),
                              ),
                              const SizedBox(height: 6),
                              LinearProgressIndicator(
                                value: quota > 0
                                    ? (used / quota).clamp(0, 1).toDouble()
                                    : null,
                              ),
                            ],
                          ),
                        ),
                        if (pending != null)
                          DecorationListItem(
                            leading: const GlyphIcon(AppGlyphs.refresh),
                            title: Text(
                              localizeZh(
                                '已预约降为${xboardAsString(pending['name'])}套餐，'
                                '${_dateOfEpoch(pending['effective_at'])} 续订时生效'
                                '（年费 ${formatCentsTrim(xboardAsInt(pending['annual_cents']))}，'
                                '每月 ${xboardAsInt(pending['quota_gb'])}GB）',
                              ),
                              style: _subscriptionTitleStyle(context),
                            ),
                            subtitle: Text(
                              localizeZh('点按撤销预约，恢复原套餐'),
                              style: _subscriptionSubtitleStyle(context),
                            ),
                            onPressed: _busy
                                ? null
                                : () => unawaited(
                                    _run(
                                      () => ref
                                          .read(xboardProvider.notifier)
                                          .subscriptionCancelChangePlan(),
                                    ),
                                  ),
                          ),
                        DecorationListItem(
                          leading: const GlyphIcon(AppGlyphs.refresh),
                          title: Text(
                            localizeZh('自动续订'),
                            style: _subscriptionTitleStyle(context),
                          ),
                          subtitle: Text(
                            localizeZh('默认关；开启后到期日从余额扣年费续 12 个月，余额不足不续不欠费'),
                            style: _subscriptionSubtitleStyle(context),
                          ),
                          trailing: Switch(
                            value: subscription['auto_renew'] == true,
                            onChanged: _busy
                                ? null
                                : (value) => unawaited(
                                    _run(
                                      () => ref
                                          .read(xboardProvider.notifier)
                                          .subscriptionAutoRenew(value),
                                    ),
                                  ),
                          ),
                        ),
                        if (xboardAsInt(subscription['days_to_expiry']) <= 30)
                          DecorationListItem(
                            leading: const GlyphIcon(AppGlyphs.addCircle),
                            title: Text(
                              localizeZh('立即续订'),
                              style: _subscriptionTitleStyle(context),
                            ),
                            subtitle: Text(
                              localizeZh(
                                '确认后从资金余额扣年费 '
                                '${formatCentsTrim(xboardAsInt(subscription['renewal_annual_cents']) > 0 ? xboardAsInt(subscription['renewal_annual_cents']) : currentAnnual)}'
                                '，续 12 个月',
                              ),
                              style: _subscriptionSubtitleStyle(context),
                            ),
                            onPressed: _busy
                                ? null
                                : () async {
                                    final ok = await _confirm(
                                      '续订将从资金余额一次性扣年费，'
                                      '续 12 个月。确认续订？',
                                      confirmText: '确认续订',
                                    );
                                    if (!ok) return;
                                    await _run(
                                      () => ref
                                          .read(xboardProvider.notifier)
                                          .subscriptionRenew(confirmed: true),
                                    );
                                  },
                          ),
                        DecorationListItem(
                          leading: const GlyphIcon(AppGlyphs.close),
                          title: Text(
                            localizeZh('取消订阅并退款'),
                            style: _subscriptionTitleStyle(context),
                          ),
                          subtitle: Text(
                            localizeZh(
                              '开通 7 天内低用量退全额年费，之后按剩余整月比例退回资金余额；'
                              '超额已扣不退，取消后回按量计费',
                            ),
                            style: _subscriptionSubtitleStyle(context),
                          ),
                          onPressed: _busy
                              ? null
                              : () async {
                                  final ok = await _confirm(
                                    '取消即终止订阅回按量计费并申请退款：'
                                    '开通 7 天内且用量低退全额年费，之后按'
                                    '剩余整月比例退回资金余额，超额已扣不退，'
                                    '当月额度即时失效。确认取消？',
                                    confirmText: '确认取消',
                                  );
                                  if (!ok) return;
                                  await _run(
                                    () => ref
                                        .read(xboardProvider.notifier)
                                        .subscriptionCancel(),
                                  );
                                },
                        ),
                      ],
                    ),
                  generateSection(
                    title: localizeZh(
                      subscription == null ? '套餐（内测价）' : '调整套餐',
                    ),
                    items: [
                      for (final plan in plans)
                        _planCard(
                          context,
                          plan: plan,
                          selected:
                              _selectedPlan == xboardAsString(plan['code']),
                          current:
                              subscription != null &&
                              xboardAsString(plan['code']) ==
                                  xboardAsString(subscription['plan_code']),
                          enabled: entryOpen,
                        ),
                      DecorationListItem(
                        leading: const GlyphIcon(AppGlyphs.info),
                        title: Text(
                          localizeZh('订阅规则'),
                          style: _subscriptionTitleStyle(context),
                        ),
                        subtitle: Text(
                          localizeZh(
                            '年费开通一次扣清；升档立即生效按剩余天数补差价（确认后扣），'
                            '降档续订时生效可撤销；到期前 30/7/1 天提醒，'
                            '到期未续回按量、剩余额度清零；首月超额费封顶；'
                            '赠送天数顺延到期日不补扣',
                          ),
                          style: _subscriptionSubtitleStyle(context),
                        ),
                      ),
                    ],
                  ),
                  if (_mapList(d['charges']).isNotEmpty)
                    generateSection(
                      title: localizeZh('扣费记录'),
                      items: [
                        for (final charge in _mapList(d['charges']))
                          DecorationListItem(
                            title: Text(
                              localizeZh(
                                '${xboardAsString(charge['kind'])}'
                                ' · ${xboardAsString(charge['status'])}'
                                ' · ${formatCents(xboardAsInt(charge['amount_cents']))}',
                              ),
                              style: _subscriptionTitleStyle(context),
                            ),
                            subtitle: Text(
                              [
                                _dateOfEpoch(charge['created_at']),
                                xboardAsString(charge['failure_reason']),
                              ].where((part) => part.isNotEmpty).join(' · '),
                              style: _subscriptionSubtitleStyle(context),
                            ),
                          ),
                      ],
                    ),
                ],
              ],
            ),
          ),
          if (d != null && _error == null)
            Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 12 + context.bottomInset),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (subscription == null)
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            localizeZh('我已确认年费、每月额度、超额单价与退款规则'),
                            style: AppTextStyle.custom(
                              context,
                              size: 12,
                              leading: 17,
                            ),
                          ),
                        ),
                        Switch(
                          value: _confirmed,
                          onChanged: (value) =>
                              setState(() => _confirmed = value),
                        ),
                      ],
                    ),
                  if (mainReason != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        localizeZh(mainReason),
                        style: AppTextStyle.custom(
                          context,
                          size: 12,
                          leading: 17,
                        ).copyWith(color: context.colorScheme.onSurfaceVariant),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  SizedBox(
                    height: 52,
                    child: FilledButton(
                      style: ButtonStyle.from(
                        shape: AppShape.all(14),
                        backgroundColor: context.colorScheme.primary,
                        disabledBackgroundColor: const Color(0xFFBDBDBD),
                        foregroundColor: context.colorScheme.onPrimary,
                        disabledForegroundColor: const Color(0xFFFFFFFF),
                      ),
                      onPressed: mainEnabled ? () => unawaited(onMain()) : null,
                      child: Text(
                        localizeZh(_busy ? '处理中…' : mainLabel),
                        style: AppTextStyle.custom(
                          context,
                          size: 16,
                          leading: 21,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
