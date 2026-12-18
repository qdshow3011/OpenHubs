import 'package:shtong/views/main_tabs/stats_logic.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('daily statistics window', () {
    test('defaults to the most recent five days', () {
      expect(lastDays([1, 2, 3, 4, 5, 6, 7], statsDefaultDays), [
        3,
        4,
        5,
        6,
        7,
      ]);
      expect(lastDays([1, 2], statsDefaultDays), [1, 2]);
    });

    test('more queries cover 30 days, this month and custom spans', () {
      expect(statsRangeDays(StatsRange.last30), 30);
      expect(statsRangeDays(StatsRange.month, now: DateTime(2026, 12, 13)), 13);
      expect(statsRangeDays(StatsRange.custom, customDays: 90), 90);
    });

    test('custom range filters by day inclusively', () {
      final rows = ['2026-12-01', '2026-12-05', '2026-12-10'];
      expect(
        inDateRange(
          rows,
          (row) => row,
          DateTime(2026, 12, 5),
          DateTime(2026, 12, 10),
        ),
        ['2026-12-05', '2026-12-10'],
      );
    });

    test('csv export quotes cells that need it', () {
      expect(
        statsCsv(
          ['date', 'note'],
          [
            ['2026-12-13', 'a,"b"'],
          ],
        ),
        'date,note\n2026-12-13,"a,""b"""',
      );
    });
  });

  group('startup gate', () {
    test('no local login goes to register/login', () {
      expect(
        startupGateOf(initialized: true, authed: false),
        StartupGateKind.login,
      );
    });

    test('logged in always lands on home', () {
      expect(
        startupGateOf(initialized: true, authed: true),
        StartupGateKind.none,
      );
    });

    test('uninitialized never bounces the user', () {
      expect(
        startupGateOf(initialized: false, authed: false),
        StartupGateKind.none,
      );
    });
  });

  group('rule test', () {
    final rules = [
      (action: 'DOMAIN-SUFFIX', content: 'example.com', target: 'DIRECT'),
      (action: 'DOMAIN-KEYWORD', content: 'video', target: 'Proxy'),
      (action: 'MATCH', content: null, target: 'Proxy'),
    ];

    test('matches suffix before the catch-all', () {
      expect(matchAddedRule('www.example.com', rules)?.target, 'DIRECT');
      expect(matchAddedRule('https://cdn.video.io/x', rules)?.target, 'Proxy');
      expect(matchAddedRule('other.org', rules)?.rule, 'MATCH');
    });

    test('empty input matches nothing', () {
      expect(matchAddedRule('  ', rules), isNull);
    });
  });
}
