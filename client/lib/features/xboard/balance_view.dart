import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/features/form/form.dart';
import 'package:shtong/state.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/ui/ui.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'models.dart';
import 'state.dart';

/// The QR code, payment link and status check a checkout or recharge
/// result leads to, shared by the order and balance screens.
class XboardPaymentResultSection extends StatelessWidget {
  const XboardPaymentResultSection({
    super.key,
    required this.checkout,
    this.onCheck,
  });

  final XboardCheckoutResult checkout;
  final VoidCallback? onCheck;

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    final paymentUrl = checkout.paymentUrl;
    final paymentCode = checkout.paymentCode;
    return generateSection(
      title: appLocalizations.xboardOrderPay,
      items: [
        if (checkout.isPaid)
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.checkCircle),
            title: Text(appLocalizations.xboardOrderPaid),
          ),
        if (paymentCode != null && QrCodeView.fits(paymentCode))
          Center(child: QrCodeView(data: paymentCode)),
        if (paymentUrl != null)
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.openExternal),
            title: Text(appLocalizations.xboardOpenPayment),
            subtitle: Text(paymentUrl),
            onPressed: () {
              unawaited(
                launchUrl(
                  Uri.parse(paymentUrl),
                  mode: LaunchMode.externalApplication,
                ),
              );
            },
          ),
        if (paymentUrl != null)
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.copy),
            title: Text(appLocalizations.xboardCopyPaymentLink),
            onPressed: () {
              unawaited(dialogs.copy(paymentUrl));
            },
          ),
        if (!checkout.isPaid && onCheck != null)
          DecorationListItem(
            leading: const GlyphIcon(AppGlyphs.refresh),
            title: Text(appLocalizations.xboardOrderCheck),
            onPressed: onCheck,
          ),
      ],
    );
  }
}

class XboardBalanceView extends ConsumerStatefulWidget {
  const XboardBalanceView({super.key, this.initialAmountCents});

  /// Prefills the custom amount, as the shortfall of an order does.
  final int? initialAmountCents;

  @override
  ConsumerState<XboardBalanceView> createState() => _XboardBalanceViewState();
}

class _XboardBalanceViewState extends ConsumerState<XboardBalanceView> {
  // 方案十： tiers and unit price read the synced pricing config;
  // the current 100/200/500/1000 tiers are only the unsynced
  // fallback inside XboardPricing.
  List<int> get _quickAmounts =>
      ref.read(xboardProvider).pricing?.rechargeTiersCentsOrDefault ??
      const [10000, 20000, 50000, 100000];

  late final TextEditingController _amountController;
  int? _selectedCents;
  XboardCheckoutResult? _checkout;
  int? _status;
  var _busy = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialAmountCents;
    _amountController = TextEditingController(
      text: initial == null ? '' : (initial / 100).toStringAsFixed(2),
    );
    _selectedCents = initial == null
        ? (ref.read(xboardProvider).pricing?.rechargeTiersCentsOrDefault ??
                  const [10000])
              .first
        : null;
    final notifier = ref.read(xboardProvider.notifier);
    unawaited(notifier.refreshBalance().catchError((Object _) {}));
    unawaited(notifier.refreshPaymentMethods().catchError((Object _) {}));
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  int? get _amountCents =>
      _selectedCents ?? xboardYuanToCents(_amountController.text);

  Future<void> _run(Future<void> Function() run) async {
    setState(() => _busy = true);
    try {
      await run();
    } catch (e) {
      if (mounted) {
        await dialogs.showAlert(
          title: context.appLocalizations.tip,
          message: TextSpan(
            text: userFacingErrorMessage(e, context.appLocalizations),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _rechargeWith(XboardPaymentMethod method) async {
    final amount = _amountCents;
    final minCents =
        ref.read(xboardProvider).pricing?.minRechargeCents ?? 10000;
    if (amount == null || amount < minCents) {
      await dialogs.showAlert(
        title: context.appLocalizations.tip,
        message: TextSpan(text: localizeZh('最低充值 ${formatCents(minCents)}')),
      );
      return;
    }
    await _run(() async {
      final result = await ref
          .read(xboardProvider.notifier)
          .recharge(amount, method.id);
      if (!mounted) return;
      setState(() {
        _checkout = result;
        _status = result.isPaid ? 1 : 0;
      });
      if (result.isPaid) {
        await ref.read(xboardProvider.notifier).refreshBalance();
      }
      final url = result.paymentUrl;
      if (url != null) {
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      }
    });
  }

  Future<void> _check() async {
    final tradeNo = _checkout?.tradeNo ?? '';
    if (tradeNo.isEmpty) return;
    await _run(() async {
      final notifier = ref.read(xboardProvider.notifier);
      final status = await notifier.checkRecharge(tradeNo);
      if (!mounted) return;
      setState(() => _status = status);
      await notifier.refreshBalance();
    });
  }

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    final state = ref.watch(xboardProvider);
    final balance = state.balanceInfo?.balance ?? state.userInfo?.balance;
    final logs = state.balanceInfo?.logs ?? const <XboardBalanceLog>[];
    final checkout = _checkout;
    final amount = _amountCents ?? 0;
    return Scaffold(
      title: appLocalizations.xboardRecharge,
      isLoading: _busy || state.busy,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: appLocalizations.xboardRefresh,
          isLoading: state.busy,
          onPressed: () {
            unawaited(
              globalState.safeRun(
                () => ref.read(xboardProvider.notifier).refreshBalance(),
                silence: false,
                title: appLocalizations.xboardBalance,
              ),
            );
          },
        ),
      ],
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [
          generateSection(
            title: appLocalizations.xboardBalance,
            items: [
              DecorationListItem(
                title: Text(appLocalizations.xboardBalance),
                trailing: Text(balance == null ? '-' : formatCents(balance)),
              ),
              if (_status == 1)
                DecorationListItem(
                  leading: const GlyphIcon(AppGlyphs.checkCircle),
                  title: Text(appLocalizations.xboardOrderPaid),
                ),
            ],
          ),
          if (isPureVpnFlavor)
            generateSection(
              items: [
                DecorationListItem(
                  leading: const GlyphIcon(AppGlyphs.lock),
                  title: Text(localizeZh(pureVpnPrivacyTitle)),
                  subtitle: Text(
                    localizeZh(
                      '购买前明示：我们收集账号、余额流水、所选节点、连接时间、'
                      '客户端统计的流量字节数、延迟测试与设备标识，用于登录、'
                      '连接、计费与设备上限；不收集浏览内容，不向第三方出售、'
                      '使用或披露你的数据。全文见「我的—$pureVpnPrivacyTitle」。',
                    ),
                  ),
                ),
              ],
            ),
          generateSection(
            items: [
              DecorationListItem(
                title: Text(localizeZh(xboardTrafficPriceLine(state.pricing))),
                subtitle: Text(
                  localizeZh(
                    '最低充值 ${formatCents(state.pricing?.minRechargeCentsOrDefault ?? state.rechargeMinCents)}',
                  ),
                ),
              ),
            ],
          ),
          if (checkout == null) ...[
            generateSection(
              title: appLocalizations.xboardRechargeAmount,
              items: [
                for (final cents in _quickAmounts)
                  DecorationListItem(
                    title: Text(formatCents(cents)),
                    subtitle: state.pricing?.hkdOfCents(cents) == null
                        ? null
                        : Text(
                            localizeZh(
                              '约 HK\$${state.pricing!.hkdOfCents(cents)!.toStringAsFixed(2)}（港币汇算）',
                            ),
                          ),
                    trailing: _selectedCents == cents
                        ? const GlyphIcon(AppGlyphs.check)
                        : null,
                    onPressed: () => setState(() => _selectedCents = cents),
                  ),
                FormRow(
                  title: appLocalizations.xboardCustomAmount,
                  trailing: FormRowTextField(
                    controller: _amountController,
                    hintText: '0.00',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.done,
                    autocorrect: false,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    onChanged: (_) => setState(() => _selectedCents = null),
                  ),
                ),
              ],
            ),
            generateSection(
              title: appLocalizations.xboardPaymentMethod,
              items: [
                for (final method in state.paymentMethods)
                  DecorationListItem(
                    leading: const GlyphIcon(AppGlyphs.exchanges),
                    title: Text(method.name),
                    subtitle: Text(
                      '${appLocalizations.xboardHandlingFee}: '
                      '${formatCents(method.handlingFeeFixed + amount * method.handlingFeePercent ~/ 100)}',
                    ),
                    trailing: Text(
                      formatCents(
                        amount +
                            method.handlingFeeFixed +
                            amount * method.handlingFeePercent ~/ 100,
                      ),
                    ),
                    onPressed: _busy ? null : () => _rechargeWith(method),
                  ),
                if (state.paymentMethods.isEmpty)
                  DecorationListItem(
                    title: Text(appLocalizations.xboardPaymentMethod),
                    onPressed: () {
                      unawaited(
                        globalState.safeRun(
                          () => ref
                              .read(xboardProvider.notifier)
                              .refreshPaymentMethods(),
                          silence: false,
                          title: appLocalizations.xboardPaymentMethod,
                        ),
                      );
                    },
                  ),
              ],
            ),
          ] else ...[
            XboardPaymentResultSection(
              checkout: checkout,
              onCheck: _busy ? null : _check,
            ),
            generateSection(
              items: [
                DecorationListItem(
                  leading: const GlyphIcon(AppGlyphs.addCircle),
                  title: Text(appLocalizations.xboardRecharge),
                  onPressed: () => setState(() {
                    _checkout = null;
                    _status = null;
                  }),
                ),
              ],
            ),
          ],
          generateSection(
            title: appLocalizations.xboardBalanceLogs,
            items: [
              if (logs.isEmpty)
                DecorationListItem(
                  title: Text(appLocalizations.xboardBalanceLogsEmpty),
                ),
              for (final log in logs)
                DecorationListItem(
                  title: Text(
                    log.remark.isNotEmpty
                        ? log.remark
                        : log.type.isNotEmpty
                        ? log.type
                        : log.tradeNo,
                  ),
                  subtitle: Text(
                    [
                      if (log.createdAt > 0)
                        DateTime.fromMillisecondsSinceEpoch(
                          log.createdAt * 1000,
                        ).show,
                      '${appLocalizations.xboardBalance} '
                          '${formatCents(log.balanceAfter)}',
                    ].join(' · '),
                  ),
                  trailing: Text(formatSignedCents(log.amount)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
