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

import 'package:shtong/features/quick_connect/auto_connect.dart';
import 'package:shtong/features/quick_connect/logic.dart';

import 'balance_view.dart';
import 'api_client.dart';
import 'devices_view.dart';
import 'models.dart';
import 'scheme3.dart';
import 'scheme4.dart';
import 'state.dart';

class XboardView extends ConsumerStatefulWidget {
  const XboardView({super.key, this.onAuthed});

  /// Startup flow hook (v0.2.24): when set, a successful
  /// login/register hands control back instead of going home, so
  /// the startup function page comes next.
  final VoidCallback? onAuthed;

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
          ? appLocalizations.mineAccount
          : appLocalizations.xboard,
      body: NullStatusSwitcher(
        isLoading: !state.initialized,
        child: state.authed && widget.onAuthed == null
            ? _XboardAccountView(state: state)
            : _XboardAuthView(
                baseUrl: state.baseUrl,
                onAuthed: widget.onAuthed,
              ),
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
              title: Text(
                appLocalizations.xboardLoggedInAs(
                  state.accountLabel.isEmpty ? state.email : state.accountLabel,
                ),
              ),
              subtitle: Text(
                state.billingState?.isSubscribed == true &&
                        state.accountStatus != 'banned'
                    ? localizeZh(state.billingState!.line('account_subtitle'))
                    : switch (state.accountStatus) {
                        'trial' => appLocalizations.accountStatusTrial,
                        'insufficient_balance' =>
                          appLocalizations.accountStatusInsufficient,
                        'banned' => appLocalizations.accountStatusBanned,
                        _ => appLocalizations.accountStatusActive,
                      },
              ),
            ),
            if (state.balanceInfo != null || userInfo != null) ...[
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.addCircle),
                title: Text(appLocalizations.xboardBalance),
                trailing: Text(
                  formatCents(state.balanceInfo?.balance ?? userInfo!.balance),
                ),
              ),
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.addCircle),
                title: Text(appLocalizations.mineBalanceRecharge),
                trailing: const GlyphIcon(AppGlyphs.chevronForward),
                onPressed: () {
                  BaseNavigator.push(context, const XboardBalanceView());
                },
              ),
            ],
            if (userInfo != null && userInfo.commissionBalance > 0)
              DecorationListItem(
                title: Text(localizeZh('存量赠送余额（兑现中）')),
                trailing: Text(formatCents(userInfo.commissionBalance)),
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
            ListItem.open(
              leading: const GlyphIcon(AppGlyphs.devices),
              title: Text(appLocalizations.devices),
              widget: const XboardDevicesView(),
            ),
          ],
        ),
        generateSection(
          items: [
            if (_healthText(context, state) case final health?)
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.warning),
                title: Text(health),
                subtitle: Text(appLocalizations.mineBalanceRecharge),
              ),
            DecorationListItem(
              leading: const GlyphIcon(AppGlyphs.refresh),
              title: Text(appLocalizations.syncNow),
              subtitle: Text(
                localizeZh(
                  syncStatusText(
                    busy: state.busy,
                    lastSyncAt: state.lastSyncAt,
                    syncError: state.syncError,
                  ),
                ),
              ),
              onPressed: state.busy
                  ? null
                  : () {
                      unawaited(
                        // 方案5四: 同步失败页面明示+重试, 不弹窗不打堆栈。
                        globalState.safeRun(
                          () => notifier.syncAccount(),
                          silence: true,
                          title: appLocalizations.syncNow,
                        ),
                      );
                    },
            ),
          ],
        ),
        generateSection(
          items: [
            DecorationListItem(
              leading: const GlyphIcon(AppGlyphs.close),
              title: Text(
                appLocalizations.xboardLogout,
                style: TextStyle(color: context.colorScheme.error),
              ),
              onPressed: () {
                ref.read(autoConnectProvider.notifier).markManualDisconnect();
                unawaited(
                  globalState
                      .safeRun(
                        () => ref.read(xboardProvider.notifier).logout(),
                        silence: false,
                        title: appLocalizations.xboardLogout,
                      )
                      .then((_) {
                        if (!ref.read(xboardProvider).authed &&
                            context.mounted) {
                          final navigator = Navigator.of(context);
                          if (navigator.canPop()) {
                            navigator.popUntil((route) => route.isFirst);
                          }
                        }
                      }),
                );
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
    SubscriptionHealth.deviceLimitReached => l10n.subscriptionDeviceLimit,
    SubscriptionHealth.banned => l10n.authAccountBanned,
    SubscriptionHealth.insufficientBalance => l10n.accountStatusInsufficient,
    SubscriptionHealth.trial => l10n.accountStatusTrial,
    SubscriptionHealth.syncFailed => l10n.syncFailedRetry,
    SubscriptionHealth.ok || SubscriptionHealth.signedOut => null,
  };
}

enum _XboardAuthMode { login, register, forget }

class _XboardAuthView extends ConsumerStatefulWidget {
  const _XboardAuthView({required this.baseUrl, this.onAuthed});

  final String baseUrl;
  final VoidCallback? onAuthed;

  @override
  ConsumerState<_XboardAuthView> createState() => _XboardAuthViewState();
}

class _XboardAuthViewState extends ConsumerState<_XboardAuthView> {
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
  Map<String, Object?>? _recovery;
  String? _error;
  String? _emailError;
  String? _passwordError;
  String? _confirmError;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
    _passwordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
    _codeController = TextEditingController();
    _inviteController = TextEditingController();
    // 方案3二预热 + 找回口径明示（降级工单不假装发码）。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final notifier = ref.read(xboardProvider.notifier);
      notifier.prewarmPanel();
      unawaited(
        notifier.recoveryInfo().then((info) {
          if (mounted && info != null) setState(() => _recovery = info);
        }),
      );
    });
  }

  @override
  void dispose() {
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
    final url = widget.baseUrl.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (!isValidPanelBaseUrl(url)) {
      setState(() => _error = appLocalizations.xboardInvalidPanelUrl);
      return;
    }
    final identity = parseAccount(email);
    if (!identity.isValid) {
      setState(() => _emailError = localizeZh(identity.error ?? '请输入手机号或邮箱'));
      _emailFocus.requestFocus();
      return;
    }
    if (_mode == _XboardAuthMode.forget &&
        !recoveryCodeEnabled(_recovery, identity.kind)) {
      setState(() => _error = localizeZh(recoveryNotice(_recovery)));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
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
            dialogs.showBanner(localizeZh('邀请码无效，已按无邀请完成注册'));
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
        final raw = userFacingErrorMessage(e, context.appLocalizations);
        final message = localizeZh(
          authErrorNotice(
            e is XboardException && e.statusCode != null
                ? '${e.reason ?? ''} HTTP ${e.statusCode} $raw'
                : raw,
            isRegister: _mode == _XboardAuthMode.register,
          ),
        );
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
    ref.read(autoConnectProvider.notifier).markManualConnect();
    // No signing terms on the startup login/register page and no
    // consent recorded from it (user ruling 2026-12-27); the full
    // text remains viewable from the tools page.
    final onAuthed = widget.onAuthed;
    if (onAuthed != null) {
      onAuthed();
      return;
    }
    ref
        .read(currentPageLabelProvider.notifier)
        .toPage(isPureVpnFlavor ? PageLabel.dashboard : PageLabel.ai);
    final navigator = Navigator.of(context);
    if (navigator.canPop()) navigator.popUntil((route) => route.isFirst);
  }

  void _sendCode() {
    final appLocalizations = context.appLocalizations;
    final email = _emailController.text.trim();
    final identity = parseAccount(email);
    if (!identity.isValid) {
      setState(() => _emailError = localizeZh(identity.error ?? '请输入手机号或邮箱'));
      _emailFocus.requestFocus();
      return;
    }
    if (!recoveryCodeEnabled(_recovery, identity.kind)) {
      setState(() => _error = localizeZh(recoveryNotice(_recovery)));
      return;
    }
    unawaited(
      globalState.safeRun(
        () => identity.kind == AccountKind.phone
            ? ref.read(xboardProvider.notifier).sendSmsCode(email)
            : ref.read(xboardProvider.notifier).sendEmailCode(email),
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
        if (isForget)
          Text(
            localizeZh(recoveryNotice(_recovery)),
            style: AppTextStyle.footnote.of(context),
          ),
        _AuthField(
          label: localizeZh('手机号或邮箱'),
          controller: _emailController,
          focusNode: _emailFocus,
          glyph: AppGlyphs.account,
          errorText: _emailError,
          enabled: !_saving,
          keyboardType: TextInputType.text,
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
            label: localizeZh('验证码（短信或邮箱）'),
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
                      Text(
                        localizeZh(
                          loginPhaseText(
                            ref.watch(
                              xboardProvider.select(
                                (state) => state.loginPhase,
                              ),
                            ),
                          ),
                        ),
                      ),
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
}

/// Brand head for the auth page: graphic logo (hub-nodes mark) and app name.
class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 8,
      children: [
        const _BrandLogo(),
        const SizedBox(height: 4),
        Text(
          'OpenHubs',
          style: AppTextStyle.title1.of(context, emphasized: true),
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
    this.hintText,
    this.focusNode,
    this.errorText,
    this.enabled = true,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final Glyph glyph;
  final String? hintText;
  final FocusNode? focusNode;
  final String? errorText;
  final bool enabled;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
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
