import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/providers/providers.dart';
import 'package:shtong/features/form/form.dart';
import 'package:shtong/l10n/l10n.dart';
import 'package:shtong/state.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:shtong/features/quick_connect/help_view.dart';
import 'package:shtong/features/quick_connect/logic.dart';
import 'package:shtong/views/about.dart';

import 'ai_view.dart';
import 'balance_view.dart';
import 'api_client.dart';
import 'devices_view.dart';
import 'invite_view.dart';
import 'models.dart';
import 'nodes_view.dart';
import 'orders_view.dart';
import 'plans_view.dart';
import 'state.dart';
import 'tickets_view.dart';
import 'package:shtong/views/main_tabs/usage_pages.dart';

class XboardView extends ConsumerStatefulWidget {
  const XboardView({super.key});

  @override
  ConsumerState<XboardView> createState() => _XboardViewState();
}

class _XboardViewState extends ConsumerState<XboardView> {
  @override
  void initState() {
    super.initState();
    unawaited(ref.read(xboardProvider.notifier).init());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(xboardProvider);
    final appLocalizations = context.appLocalizations;
    return Scaffold(
      title: state.authed
          ? appLocalizations.navUserCenter
          : appLocalizations.xboard,
      body: NullStatusSwitcher(
        isLoading: !state.initialized,
        child: state.authed
            ? _XboardAccountView(state: state)
            : _XboardAuthView(baseUrl: state.baseUrl),
      ),
    );
  }
}

class _XboardAccountView extends ConsumerWidget {
  const _XboardAccountView({required this.state});

  final XboardState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final subscribe = state.subscribe;
    final userInfo = state.userInfo;
    final notifier = ref.read(xboardProvider.notifier);
    return ListView(
      padding: context.listInsets.page().copyWith(
        top: context.sectionsTopPadding,
        bottom: 20 + context.bottomInset,
      ),
      children: [
        generateSection(
          title: appLocalizations.xboardAccount,
          items: [
            DecorationListItem(
              leading: const GlyphIcon(AppGlyphs.account),
              title: Text(appLocalizations.xboardLoggedInAs(state.email)),
              subtitle: subscribe?.plan == null
                  ? Text(appLocalizations.xboardNoPlan)
                  : Text(subscribe!.plan!.name),
            ),
            if (state.balanceInfo != null || userInfo != null)
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.addCircle),
                title: Text(appLocalizations.xboardRecharge),
                subtitle: Text(appLocalizations.xboardBalance),
                trailing: Text(
                  formatCents(state.balanceInfo?.balance ?? userInfo!.balance),
                ),
                onPressed: () {
                  BaseNavigator.push(context, const XboardBalanceView());
                },
              ),
            if (userInfo != null && userInfo.commissionBalance > 0)
              DecorationListItem(
                title: Text(appLocalizations.xboardCommissionBalance),
                trailing: Text(formatCents(userInfo.commissionBalance)),
              ),
            if (subscribe != null)
              DecorationListItem(
                title: Text(appLocalizations.xboardTraffic),
                subtitle: SubscriptionInfoView(
                  subscriptionInfo: subscribe.subscriptionInfo,
                ),
              ),
            if (state.aiOverview?.entitlement case final entitlement?)
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.sparkle),
                title: Text(appLocalizations.aiQuota),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${appLocalizations.aiRemaining} '
                      '${formatCnyCents(entitlement.remainingCents)}'
                      ' / ${formatCnyCents(entitlement.totalCents)}',
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      minHeight: 4,
                      value: entitlement.usedFraction,
                      backgroundColor: context.colorScheme.primary.opacity15,
                    ),
                  ],
                ),
              ),
            if (subscribe != null && subscribe.resetDay > 0)
              DecorationListItem(
                title: Text(appLocalizations.xboardTraffic),
                subtitle: Text(
                  appLocalizations.xboardResetDay(
                    subscribe.resetDay.toString(),
                  ),
                ),
              ),
            if (subscribe?.deviceLimit != null)
              DecorationListItem(
                title: Text(appLocalizations.xboardDeviceLimit),
                trailing: Text(subscribe!.deviceLimit.toString()),
              ),
            if (subscribe?.speedLimit != null)
              DecorationListItem(
                title: Text(appLocalizations.xboardSpeedLimit),
                trailing: Text('${subscribe!.speedLimit} Mbps'),
              ),
            if (subscribe?.expireDate != null)
              DecorationListItem(
                title: Text(appLocalizations.expireTime),
                trailing: Text(subscribe!.expireDate!.show),
              ),
          ],
        ),
        generateSection(
          title: appLocalizations.xboardVpnUsage,
          items: [
            if (state.vpnUsage case final usage?) ...[
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.status),
                title: Text(appLocalizations.xboardVpnUsageCycle),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      usage.unlimited
                          ? '${formatBytes(usage.cycleUsed)} (${appLocalizations.xboardVpnUsageUnlimited})'
                          : '${formatBytes(usage.cycleUsed)} / ${formatBytes(usage.quota!)}',
                    ),
                    if (usage.usedFraction case final fraction?) ...[
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        minHeight: 4,
                        value: fraction,
                        backgroundColor: context.colorScheme.primary.opacity15,
                      ),
                    ],
                  ],
                ),
              ),
              DecorationListItem(
                title: Text(appLocalizations.xboardVpnUsageToday),
                trailing: Text(formatBytes(usage.today)),
              ),
              DecorationListItem(
                title: Text(appLocalizations.xboardVpnUsageMonth),
                trailing: Text(formatBytes(usage.month)),
              ),
              DecorationListItem(
                title: Text(appLocalizations.xboardVpnUsageRemaining),
                trailing: Text(
                  usage.unlimited
                      ? appLocalizations.xboardVpnUsageUnlimited
                      : formatBytes(usage.remaining ?? 0),
                ),
              ),
              DecorationListItem(
                title: Text(appLocalizations.xboardVpnUsageDaily),
              ),
              for (final day in usage.daily.reversed.take(5))
                DecorationListItem(
                  title: Text(day.date),
                  trailing: Text(
                    day.hasSplit
                        ? '↑ ${formatBytes(day.upload ?? 0)}  '
                              '↓ ${formatBytes(day.download ?? 0)}'
                        : formatBytes(day.total),
                  ),
                ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.moreCircle),
                title: Text(appLocalizations.usageMoreQuery),
                widget: const VpnTrafficView(),
              ),
            ] else if (state.vpnUsageError != null)
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.warning),
                title: Text(appLocalizations.xboardVpnUsageLoadFailed),
                subtitle: Text(state.vpnUsageError!),
              )
            else
              DecorationListItem(title: Text(appLocalizations.loading)),
            if (state.vpnUsageByNode case final byNode?) ...[
              DecorationListItem(
                title: Text(appLocalizations.xboardVpnUsageByNode),
              ),
              for (final node in byNode.nodes.where((item) => item.hasData))
                DecorationListItem(
                  title: Text(node.name),
                  trailing: Text(
                    '↑ ${formatBytes(node.upload)}  ↓ ${formatBytes(node.download)}',
                  ),
                ),
              if (byNode.reportedNodes == 0)
                DecorationListItem(
                  title: Text(appLocalizations.xboardVpnUsageNoNodeData),
                ),
            ] else if (state.vpnUsageByNodeError != null)
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.warning),
                title: Text(appLocalizations.xboardVpnUsageLoadFailed),
                subtitle: Text(state.vpnUsageByNodeError!),
              ),
            DecorationListItem(
              leading: const GlyphIcon(AppGlyphs.refresh),
              title: Text(appLocalizations.syncNow),
              onPressed: () {
                unawaited(
                  globalState.safeRun(
                    () => notifier.refreshVpnUsage(),
                    silence: false,
                    title: appLocalizations.xboardVpnUsage,
                  ),
                );
              },
            ),
          ],
        ),
        generateSection(
          items: [
            if (_healthText(context, state) case final health?)
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.warning),
                title: Text(health),
                subtitle: Text(appLocalizations.nodeRateTrafficHint),
              ),
            DecorationListItem(
              leading: const GlyphIcon(AppGlyphs.refresh),
              title: Text(appLocalizations.syncNow),
              subtitle: Text(
                state.busy
                    ? appLocalizations.syncingAccount
                    : state.syncError != null
                    ? appLocalizations.syncFailedRetry
                    : state.lastSyncAt == null
                    ? appLocalizations.updateSubscription
                    : state.lastSyncAt!.show,
              ),
              onPressed: state.busy
                  ? null
                  : () {
                      unawaited(
                        globalState.safeRun(
                          () => notifier.syncAccount(),
                          silence: false,
                          title: appLocalizations.syncNow,
                        ),
                      );
                    },
            ),
          ],
        ),
        if (state.announcements.isNotEmpty)
          generateSection(
            title: appLocalizations.announcements,
            items: [
              for (final item in state.announcements)
                DecorationListItem(
                  leading: const GlyphIcon(AppGlyphs.info),
                  title: Text(item.title),
                  subtitle: item.content.isEmpty ? null : Text(item.content),
                ),
            ],
          ),
        generateSection(
          items: [
            ListItem.open(
              leading: const GlyphIcon(AppGlyphs.sparkle),
              title: Text(appLocalizations.aiModels),
              widget: const XboardAiView(),
            ),
            ListItem.open(
              leading: const GlyphIcon(AppGlyphs.sparkle),
              title: Text(appLocalizations.xboardPlans),
              widget: const XboardPlansView(),
            ),
            ListItem.open(
              leading: const GlyphIcon(AppGlyphs.devices),
              title: Text(appLocalizations.xboardNodes),
              widget: const XboardNodesView(),
            ),
            ListItem.open(
              leading: const GlyphIcon(AppGlyphs.devices),
              title: Text(appLocalizations.devices),
              widget: const XboardDevicesView(),
            ),
            ListItem.open(
              leading: const GlyphIcon(AppGlyphs.exchanges),
              title: Text(appLocalizations.xboardOrders),
              widget: const XboardOrdersView(),
            ),
            ListItem.open(
              leading: const GlyphIcon(AppGlyphs.send),
              title: Text(appLocalizations.xboardTickets),
              widget: const XboardTicketsView(),
            ),
            ListItem.open(
              leading: const GlyphIcon(AppGlyphs.link),
              title: Text(appLocalizations.xboardInvite),
              widget: const XboardInviteView(),
            ),
            ListItem.open(
              leading: const GlyphIcon(AppGlyphs.addCircle),
              title: const Text('余额充值'),
              subtitle: Text(
                state.balanceCents == null
                    ? '充值到账后 VPN 与 AI 全部开通'
                    : '当前余额 ${formatCents(state.balanceCents!)}',
              ),
              widget: const XboardBalanceView(),
            ),
            ListItem.open(
              leading: const GlyphIcon(AppGlyphs.info),
              title: Text(appLocalizations.announcements),
              widget: const HelpView(),
            ),
            ListItem.open(
              leading: const GlyphIcon(AppGlyphs.info),
              title: const Text('帮助'),
              subtitle: const Text('使用手册、公告与诊断'),
              widget: const HelpView(),
            ),
            ListItem.open(
              leading: const GlyphIcon(AppGlyphs.info),
              title: Text(appLocalizations.about),
              widget: const AboutView(),
            ),
            DecorationListItem(
              leading: const GlyphIcon(AppGlyphs.cloudDownload),
              title: Text(appLocalizations.xboardImportSubscription),
              subtitle: Text(appLocalizations.xboardImportSubscriptionDesc),
              onPressed: () {
                unawaited(
                  globalState.safeRun(
                    () => notifier.importSubscription().then(
                      (_) => dialogs.showBanner(
                        currentAppLocalizations.xboardImported,
                      ),
                    ),
                    silence: false,
                    title: appLocalizations.xboardImportSubscription,
                  ),
                );
              },
            ),
            DecorationListItem(
              leading: const GlyphIcon(AppGlyphs.refresh),
              title: Text(appLocalizations.xboardResetSubscription),
              subtitle: Text(appLocalizations.xboardResetSubscriptionTip),
              onPressed: () {
                unawaited(
                  globalState.safeRun(
                    () => notifier.resetSubscription(),
                    silence: false,
                    title: appLocalizations.xboardResetSubscription,
                  ),
                );
              },
            ),
            DecorationListItem(
              leading: const GlyphIcon(AppGlyphs.close),
              title: Text(appLocalizations.xboardLogout),
              subtitle: Text(appLocalizations.xboardConfirmLogout),
              onPressed: () {
                unawaited(notifier.logout());
              },
            ),
          ],
        ),
      ],
    );
  }
}

String? _healthText(BuildContext context, XboardState state) {
  final l10n = context.appLocalizations;
  return switch (subscriptionHealth(
    authed: state.authed,
    subscribe: state.subscribe,
    bootstrap: state.bootstrap,
    deviceCount: state.devices.isEmpty ? null : state.devices.length,
    syncFailed: state.syncError != null,
  )) {
    SubscriptionHealth.expired => l10n.subscriptionExpired,
    SubscriptionHealth.trafficExhausted => l10n.subscriptionTrafficExhausted,
    SubscriptionHealth.deviceLimitReached => l10n.subscriptionDeviceLimit,
    SubscriptionHealth.noPlan => l10n.accountSummaryNoPlan,
    SubscriptionHealth.banned => l10n.subscriptionBanned,
    SubscriptionHealth.syncFailed => l10n.syncFailedRetry,
    SubscriptionHealth.ok || SubscriptionHealth.signedOut => null,
  };
}

enum _XboardAuthMode { login, register, forget }

class _XboardAuthView extends ConsumerStatefulWidget {
  const _XboardAuthView({required this.baseUrl});

  final String baseUrl;

  @override
  ConsumerState<_XboardAuthView> createState() => _XboardAuthViewState();
}

class _XboardAuthViewState extends ConsumerState<_XboardAuthView> {
  late final TextEditingController _urlController;
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  late final TextEditingController _confirmPasswordController;
  late final TextEditingController _codeController;
  late final TextEditingController _inviteController;
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmFocus = FocusNode();
  final _inviteFocus = FocusNode();
  final _codeFocus = FocusNode();
  var _mode = _XboardAuthMode.login;
  var _saving = false;
  var _advancedExpanded = false;
  String? _error;
  String? _urlError;
  String? _emailError;
  String? _passwordError;
  String? _confirmError;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: widget.baseUrl);
    _emailController = TextEditingController();
    _passwordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
    _codeController = TextEditingController();
    _inviteController = TextEditingController();
  }

  @override
  void dispose() {
    _urlController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _codeController.dispose();
    _inviteController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    _inviteFocus.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  String _modeLabel(_XboardAuthMode mode, AppLocalizations l10n) {
    return switch (mode) {
      _XboardAuthMode.login => l10n.xboardLogin,
      _XboardAuthMode.register => l10n.xboardRegister,
      _XboardAuthMode.forget => l10n.xboardForgetPassword,
    };
  }

  void _setMode(_XboardAuthMode mode) {
    setState(() {
      _mode = mode;
      _error = null;
      _emailError = null;
      _passwordError = null;
      _confirmError = null;
    });
  }

  Future<void> _submit() async {
    if (_saving) return;
    final appLocalizations = context.appLocalizations;
    final url = _urlController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (!isValidPanelBaseUrl(url)) {
      setState(() {
        _error = appLocalizations.xboardInvalidPanelUrl;
        _urlError = appLocalizations.xboardInvalidPanelUrl;
        _advancedExpanded = true;
      });
      return;
    }
    if (email.isEmpty) {
      setState(() => _emailError = appLocalizations.xboardEmail);
      _emailFocus.requestFocus();
      return;
    }
    if (!email.contains('@') || email.startsWith('@') || email.endsWith('@')) {
      setState(() => _emailError = appLocalizations.authEmailInvalid);
      _emailFocus.requestFocus();
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
      _urlError = null;
      _emailError = null;
      _passwordError = null;
      _confirmError = null;
    });
    try {
      final notifier = ref.read(xboardProvider.notifier);
      await notifier.setBaseUrl(url);
      switch (_mode) {
        case _XboardAuthMode.login:
          await notifier.login(email, password);
          _goHome();
        case _XboardAuthMode.register:
          if (password.length < 8) {
            throw XboardException(appLocalizations.xboardPasswordTooShort);
          }
          if (_confirmPasswordController.text != password) {
            throw XboardException(appLocalizations.xboardPasswordMismatch);
          }
          final inviteDropped = await notifier.register(
            email,
            password,
            inviteCode: _inviteController.text.trim(),
          );
          if (inviteDropped && mounted) {
            dialogs.showBanner('邀请码无效，已按无邀请完成注册');
          }
          _goHome();
        case _XboardAuthMode.forget:
          await notifier.forgetPassword(
            email,
            _codeController.text.trim(),
            password,
          );
      }
    } catch (e) {
      if (mounted) {
        final message = userFacingErrorMessage(e, context.appLocalizations);
        setState(() {
          if (message == appLocalizations.xboardPasswordTooShort) {
            _passwordError = message;
          } else if (message == appLocalizations.xboardPasswordMismatch) {
            _confirmError = message;
          } else {
            _error = message;
          }
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Login/register success lands on the home tab (section 16), even
  /// with zero balance or an expired trial; home shows the status.
  void _goHome() {
    if (!mounted) return;
    ref.read(currentPageLabelProvider.notifier).toPage(PageLabel.dashboard);
    final navigator = Navigator.of(context);
    if (navigator.canPop()) navigator.popUntil((route) => route.isFirst);
  }

  void _sendCode() {
    final appLocalizations = context.appLocalizations;
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      setState(() => _emailError = appLocalizations.xboardEmail);
      _emailFocus.requestFocus();
      return;
    }
    unawaited(
      globalState.safeRun(
        () => ref.read(xboardProvider.notifier).sendEmailCode(email),
        silence: false,
        title: appLocalizations.xboardSendCode,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final isRegister = _mode == _XboardAuthMode.register;
    final isForget = _mode == _XboardAuthMode.forget;
    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        const _BrandHeader(),
        if (isForget)
          Row(
            spacing: 8,
            children: [
              IconButton(
                tooltip: l10n.back,
                icon: const GlyphIcon(AppGlyphs.chevronBack),
                onPressed: _saving
                    ? null
                    : () => _setMode(_XboardAuthMode.login),
              ),
              Text(
                l10n.xboardForgetPassword,
                style: AppTextStyle.headline.of(context, emphasized: true),
              ),
            ],
          )
        else
          SegmentedControl<_XboardAuthMode>(
            segments: [
              (_XboardAuthMode.login, l10n.xboardLogin),
              (_XboardAuthMode.register, l10n.xboardRegister),
            ],
            value: _mode,
            onChanged: _saving ? (_) {} : _setMode,
          ),
        ErrorBanner(message: _error),
        _AuthField(
          label: l10n.xboardEmail,
          controller: _emailController,
          focusNode: _emailFocus,
          glyph: AppGlyphs.account,
          hintText: context.appLocalizations.authEmailHint,
          errorText: _emailError,
          enabled: !_saving,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email, AutofillHints.username],
          onSubmitted: (_) => _passwordFocus.requestFocus(),
        ),
        _AuthField(
          label: isForget ? l10n.xboardNewPassword : l10n.xboardPassword,
          controller: _passwordController,
          focusNode: _passwordFocus,
          glyph: AppGlyphs.lock,
          hintText: context.appLocalizations.authPasswordHint,
          errorText: _passwordError,
          enabled: !_saving,
          obscure: true,
          textInputAction: isRegister || isForget
              ? TextInputAction.next
              : TextInputAction.done,
          autofillHints: [
            isRegister || isForget
                ? AutofillHints.newPassword
                : AutofillHints.password,
          ],
          onSubmitted: (_) {
            if (isRegister) {
              _confirmFocus.requestFocus();
            } else if (isForget) {
              _codeFocus.requestFocus();
            } else {
              unawaited(_submit());
            }
          },
        ),
        if (_mode == _XboardAuthMode.login)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: _saving
                  ? null
                  : () => _setMode(_XboardAuthMode.forget),
              child: Text(l10n.xboardForgetPassword),
            ),
          ),
        if (isRegister)
          _AuthField(
            label: l10n.xboardConfirmPassword,
            controller: _confirmPasswordController,
            focusNode: _confirmFocus,
            glyph: AppGlyphs.lock,
            hintText: context.appLocalizations.authConfirmPasswordHint,
            errorText: _confirmError,
            enabled: !_saving,
            obscure: true,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
            onSubmitted: (_) => _inviteFocus.requestFocus(),
          ),
        if (isRegister)
          _AuthField(
            label: l10n.xboardInviteCodeOptional,
            controller: _inviteController,
            focusNode: _inviteFocus,
            glyph: AppGlyphs.key,
            hintText: l10n.optional,
            enabled: !_saving,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => unawaited(_submit()),
          ),
        if (isForget) ...[
          _AuthField(
            label: l10n.xboardEmailCode,
            controller: _codeController,
            focusNode: _codeFocus,
            glyph: AppGlyphs.send,
            hintText: context.appLocalizations.authCodeHint,
            enabled: !_saving,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.oneTimeCode],
            onSubmitted: (_) => unawaited(_submit()),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: _saving ? null : _sendCode,
              child: Text(l10n.xboardSendCode),
            ),
          ),
        ],
        SizedBox(
          height: 52,
          child: FilledButton(
            style: ButtonStyle.from(shape: AppShape.all(20)),
            onPressed: _saving ? null : () => unawaited(_submit()),
            child: _saving
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 8,
                    children: [
                      ActivityIndicator(
                        size: 16,
                        color: context.colorScheme.onPrimary,
                      ),
                      Text(_modeLabel(_mode, l10n)),
                    ],
                  )
                : Text(
                    isForget
                        ? l10n.xboardResetPassword
                        : _modeLabel(_mode, l10n),
                  ),
          ),
        ),
        if (!isForget)
          Center(
            child: TextButton(
              onPressed: _saving
                  ? null
                  : () => _setMode(
                      isRegister
                          ? _XboardAuthMode.login
                          : _XboardAuthMode.register,
                    ),
              child: Text(
                isRegister
                    ? context.appLocalizations.authToLogin
                    : context.appLocalizations.authToRegister,
              ),
            ),
          ),
        _advancedSettings(context),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 600;
        final content = AutofillGroup(child: form);
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            wide ? 24 : 20,
            context.contentTopPadding,
            wide ? 24 : 20,
            24 + context.bottomInset,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: wide
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 32,
                      ),
                      decoration: ShapeDecoration(
                        color: SurfaceLevel.card.colorOf(context.colorScheme),
                        shape: AppShape.all(28).copyWith(
                          side: BorderSide(
                            color: context.colorScheme.outlineVariant,
                          ),
                        ),
                      ),
                      child: content,
                    )
                  : content,
            ),
          ),
        );
      },
    );
  }

  Widget _advancedSettings(BuildContext context) {
    final l10n = context.appLocalizations;
    final colorScheme = context.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PressSurface(
          fill: Colors.transparent,
          shape: AppShape.all(16),
          onPressed: () =>
              setState(() => _advancedExpanded = !_advancedExpanded),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              spacing: 8,
              children: [
                GlyphIcon(
                  AppGlyphs.settings,
                  size: 18,
                  color: colorScheme.onSurfaceVariant,
                ),
                Expanded(
                  child: Text(
                    context.appLocalizations.advancedSettings,
                    style: AppTextStyle.footnote
                        .of(context, emphasized: true)
                        .copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                ),
                GlyphIcon(
                  _advancedExpanded
                      ? AppGlyphs.chevronUp
                      : AppGlyphs.chevronDown,
                  size: 18,
                  color: colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
        if (_advancedExpanded)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: _AuthField(
              label: l10n.xboardPanelUrl,
              controller: _urlController,
              glyph: AppGlyphs.link,
              hintText: l10n.xboardPanelUrlHint,
              errorText: _urlError,
              enabled: !_saving,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.done,
              inputFormatters: TextInputLimits.limit(TextInputLimits.url),
              onSubmitted: (_) => unawaited(_submit()),
            ),
          ),
      ],
    );
  }
}

/// Brand head for the auth page: graphic logo (hub-nodes mark), app name
/// and tagline.
class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    return Column(
      spacing: 8,
      children: [
        const _BrandLogo(),
        const SizedBox(height: 4),
        Text(
          'BestHubs',
          style: AppTextStyle.title1.of(context, emphasized: true),
        ),
        Text(
          context.appLocalizations.brandTagline,
          style: AppTextStyle.subheadline
              .of(context)
              .copyWith(color: colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _BrandLogo extends StatelessWidget {
  const _BrandLogo();

  @override
  Widget build(BuildContext context) {
    // The logo artwork carries its own rounded teal tile with transparent
    // corners, so it sits directly on light and dark surfaces alike.
    return ClipPath(
      clipper: ShapeBorderClipper(shape: AppShape.all(18)),
      child: const Image(
        image: AssetImage('assets/images/logo.png'),
        width: 76,
        height: 76,
      ),
    );
  }
}

class _AuthField extends StatefulWidget {
  const _AuthField({
    required this.label,
    required this.controller,
    required this.glyph,
    required this.hintText,
    this.focusNode,
    this.errorText,
    this.enabled = true,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.inputFormatters,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final Glyph glyph;
  final String hintText;
  final FocusNode? focusNode;
  final String? errorText;
  final bool enabled;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onSubmitted;

  @override
  State<_AuthField> createState() => _AuthFieldState();
}

class _AuthFieldState extends State<_AuthField> {
  var _obscured = true;

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final colorScheme = context.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(
          widget.label,
          style: AppTextStyle.footnote
              .of(context, emphasized: true)
              .copyWith(color: colorScheme.onSurfaceVariant),
        ),
        FilledInputTheme(
          borderRadius: BorderRadius.circular(20),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          child: TextField(
            controller: widget.controller,
            focusNode: widget.focusNode,
            enabled: widget.enabled,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            obscureText: widget.obscure && _obscured,
            autocorrect: false,
            enableSuggestions: !widget.obscure,
            autofillHints: widget.autofillHints,
            inputFormatters: widget.inputFormatters,
            onSubmitted: widget.onSubmitted,
            decoration: InputDecoration(
              hintText: widget.hintText,
              errorText: widget.errorText,
              prefixIcon: GlyphIcon(
                widget.glyph,
                size: 20,
                color: colorScheme.onSurfaceVariant,
              ),
              suffixIcon: widget.obscure
                  ? IconButton(
                      tooltip: _obscured
                          ? l10n.showPassword
                          : l10n.hidePassword,
                      icon: GlyphIcon(
                        _obscured ? AppGlyphs.eye : AppGlyphs.eyeOff,
                        size: 20,
                      ),
                      onPressed: widget.enabled
                          ? () => setState(() => _obscured = !_obscured)
                          : null,
                    )
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}
