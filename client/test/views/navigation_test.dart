import 'package:shtong/common/app_localizations.dart';
import 'package:shtong/common/l10n_labels.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/views/navigation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('no navigation view carries a global key of its own', (
    tester,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      Builder(
        builder: (value) {
          context = value;
          return const SizedBox();
        },
      ),
    );

    final items = navigation.getItems(openLogs: true, hasProxies: true);

    for (final item in items) {
      expect(item.builder(context).key, isNot(isA<GlobalKey>()));
    }
  });

  List<PageLabel> labelsFor(
    NavigationItemMode mode, {
    bool capturing = false,
  }) => [
    for (final item in navigation.getItems(
      openLogs: true,
      hasProxies: true,
      capturing: capturing,
    ))
      if (item.modes.contains(mode)) item.label,
  ];

  test('the main menu is the four fixed entries on desktop and mobile', () {
    for (final capturing in [false, true]) {
      for (final mode in [
        NavigationItemMode.desktop,
        NavigationItemMode.mobile,
      ]) {
        expect(labelsFor(mode, capturing: capturing), [
          PageLabel.ai,
          PageLabel.connectAi,
          PageLabel.dashboard,
          PageLabel.mine,
        ], reason: '$mode capturing=$capturing');
      }
    }
  });

  test('menu labels are unified on mobile and desktop', () {
    loadAppLocalizations(const Locale('zh'));
    addTearDown(() => loadAppLocalizations(const Locale('en')));
    expect(PageLabel.ai.labelFor(isMobile: true), '首页');
    expect(PageLabel.ai.labelFor(isMobile: false), '首页');
    expect(PageLabel.dashboard.labelFor(isMobile: true), '联网');
    expect(PageLabel.dashboard.labelFor(isMobile: false), '联网');
    expect(PageLabel.connectAi.labelFor(isMobile: true), '接入AI');
    expect(PageLabel.connectAi.labelFor(isMobile: false), '接入AI');
    expect(PageLabel.mine.labelFor(isMobile: true), '我的');
    expect(PageLabel.mine.labelFor(isMobile: false), '我的');
  });

  test('logs open from the tools list alone', () {
    for (final mode in NavigationItemMode.values) {
      expect(
        labelsFor(mode).contains(PageLabel.logs),
        mode == NavigationItemMode.more,
        reason: '$mode',
      );
    }
  });

  test('requests and resources live under mine, not the tab bar', () {
    for (final mode in NavigationItemMode.values) {
      expect(labelsFor(mode), isNot(contains(PageLabel.requests)));
      expect(labelsFor(mode), isNot(contains(PageLabel.resources)));
    }
    expect(labelsFor(NavigationItemMode.more), contains(PageLabel.logs));
  });
}
