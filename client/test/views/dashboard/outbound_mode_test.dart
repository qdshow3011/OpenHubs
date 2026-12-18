import 'package:shtong/common/common.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/providers/providers.dart';
import 'package:shtong/state.dart';
import 'package:shtong/views/dashboard/layout.dart';
import 'package:shtong/views/dashboard/widgets/outbound_mode.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_app.dart';
import '../../helpers/test_profiles.dart';
import '../../helpers/host_scaffold.dart';

void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer(
      overrides: [profilesProvider.overrideWith(TestProfiles.new)],
    );
    globalState.container = container;
  });

  tearDown(() => container.dispose());

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    double width = 360,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TestApp(
          child: HostScaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: MediaQuery.withClampedTextScaling(
                  minScaleFactor: textScale,
                  maxScaleFactor: textScale,
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('the card shows fixed smart routing only', (tester) async {
    await pump(tester, const OutboundModeCard());

    expect(find.text(Mode.rule.label), findsWidgets);
    expect(find.text(Mode.global.label), findsNothing);
    expect(find.text(Mode.direct.label), findsNothing);
    expect(container.read(patchClashConfigProvider).mode, Mode.rule);
  });

  testWidgets('a global mode from the routing row is reported, not reset', (
    tester,
  ) async {
    container
        .read(patchClashConfigProvider.notifier)
        .update((state) => state.copyWith(mode: Mode.global));
    await pump(tester, const OutboundModeCard());
    await tester.pumpAndSettle();

    expect(container.read(patchClashConfigProvider).mode, Mode.global);
    expect(find.text(Mode.global.label), findsWidgets);
  });

  testWidgets('the desktop bar shows fixed smart routing', (tester) async {
    await pump(
      tester,
      const DashboardDensityScope(
        density: DashboardDensity.standard,
        scale: 1,
        child: SizedBox(height: 64, child: OutboundModeBar()),
      ),
      width: 600,
    );

    expect(find.text(Mode.rule.label), findsWidgets);
    expect(find.text(Mode.global.label), findsNothing);
    expect(container.read(patchClashConfigProvider).mode, Mode.rule);
  });

  testWidgets('large text on a narrow phone still fits', (tester) async {
    await pump(tester, const OutboundModeCard(), width: 300, textScale: 1.4);

    expect(tester.takeException(), isNull);
  });
}
