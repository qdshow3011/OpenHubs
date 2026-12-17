import 'dart:async';

import 'package:shtong/features/quick_connect/auto_connect.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/features/xboard/view.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'stats_logic.dart';

/// Cold-start routing (v0.2.2): no local login -> register/login;
/// logged in always lands on home, whatever the balance or trial
/// state. No plan/shop window exists any more.
class StartupGate extends ConsumerStatefulWidget {
  const StartupGate({super.key, required this.child});

  static var enabled = true;

  final Widget child;

  @override
  ConsumerState<StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends ConsumerState<StartupGate> {
  var _handled = false;
  var _open = false;

  @override
  void initState() {
    super.initState();
    if (StartupGate.enabled) unawaited(_check());
  }

  Future<void> _check() async {
    final notifier = ref.read(xboardProvider.notifier);
    await notifier.init().catchError((Object _) {});
    if (!mounted || _handled) return;
    final state = ref.read(xboardProvider);
    if (state.authed) {
      await notifier.syncAccount().catchError((Object _) {});
      if (!mounted || _handled) return;
      // OpenHub新修改方案一第2项： opening the app connects the
      // VPN automatically on the best node, no manual step.
      unawaited(ref.read(autoConnectProvider.notifier).startupAutoConnect());
    }
    final gate = startupGateOf(
      initialized: ref.read(xboardProvider).initialized,
      authed: ref.read(xboardProvider).authed,
    );
    _handled = true;
    if (gate == StartupGateKind.login) await _openLogin();
  }

  Future<void> _openLogin() async {
    if (_open || !mounted) return;
    _open = true;
    await pushNestedPage<void>(context, const XboardView());
    _open = false;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
