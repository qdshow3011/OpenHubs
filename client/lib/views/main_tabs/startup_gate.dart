import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/features/quick_connect/logic.dart';
import 'package:shtong/features/xboard/plans_view.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/features/xboard/view.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'stats_logic.dart';

/// Cold-start routing: no local login -> register/login window; logged
/// in always lands on home, whatever the balance or trial state
/// (section 16). The startup account sync also refreshes the model
/// board and prices in the background (sections 4.3, 7).
class StartupGate extends ConsumerStatefulWidget {
  const StartupGate({super.key, required this.child});

  /// Widget tests that pump the home shell turn the cold-start routing
  /// off; the app itself never does.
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
    var state = ref.read(xboardProvider);
    if (state.authed) {
      // Wait for the account sync init kicked off; its failure is recorded
      // as syncError and must not bounce the user anywhere.
      await notifier.syncAccount().catchError((Object _) {});
      if (!mounted || _handled) return;
      state = ref.read(xboardProvider);
    }
    final health = subscriptionHealth(
      authed: state.authed,
      subscribe: state.subscribe,
      bootstrap: state.bootstrap,
      syncFailed: state.syncError != null,
    );
    final gate = startupGateOf(
      initialized: state.initialized,
      authed: state.authed,
      hasPlan:
          state.subscribe?.plan != null ||
          (state.bootstrap?.planName.isNotEmpty ?? false),
      expired: health == SubscriptionHealth.expired,
      trafficExhausted: health == SubscriptionHealth.trafficExhausted,
      syncFailed: state.syncError != null,
      hasSubscriptionData: state.subscribe != null || state.bootstrap != null,
    );
    if (gate == StartupGateKind.none) {
      _handled = true;
      return;
    }
    _handled = true;
    await _openGate(gate);
  }

  Future<void> _openGate(StartupGateKind gate) async {
    if (_open || !mounted) return;
    _open = true;
    final l10n = context.appLocalizations;
    final reason = switch (gate) {
      StartupGateKind.shopNoPlan => l10n.startupNoPlan,
      StartupGateKind.shopExpired => l10n.startupExpired,
      StartupGateKind.shopExhausted => l10n.startupExhausted,
      _ => null,
    };
    if (reason != null) {
      dialogs.showBanner(reason);
    }
    await pushNestedPage<void>(
      context,
      gate == StartupGateKind.login
          ? const XboardView()
          : const XboardPlansView(),
    );
    _open = false;
    // After login the auth view has already routed to the home tab;
    // nothing else intercepts, whatever the balance or trial state.
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
