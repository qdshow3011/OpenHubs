/// Shared rules for every daily statistic in the v0.2.0 tabs: the default
/// view keeps only the most recent five days, longer windows live behind
/// the "more queries" entry (30 days / this month / custom range / export).
const statsDefaultDays = 5;

enum StatsRange { last5, last30, month, custom }

/// The last [days] rows of a date-ascending daily series.
List<T> lastDays<T>(List<T> daily, int days) {
  if (days <= 0 || daily.length <= days) return List.of(daily);
  return daily.sublist(daily.length - days);
}

/// Rows whose `yyyy-MM-dd` date falls in [from]..[to] (inclusive, by day).
List<T> inDateRange<T>(
  List<T> daily,
  String Function(T row) dateOf,
  DateTime from,
  DateTime to,
) {
  final start = DateTime(from.year, from.month, from.day);
  final end = DateTime(to.year, to.month, to.day);
  return [
    for (final row in daily)
      if (DateTime.tryParse(dateOf(row)) case final date?)
        if (!DateTime(date.year, date.month, date.day).isBefore(start) &&
            !DateTime(date.year, date.month, date.day).isAfter(end))
          row,
  ];
}

/// Days to request/show for a range; custom is bounded by its span.
int statsRangeDays(StatsRange range, {DateTime? now, int customDays = 30}) {
  return switch (range) {
    StatsRange.last5 => statsDefaultDays,
    StatsRange.last30 => 30,
    StatsRange.month => (now ?? DateTime.now()).day,
    StatsRange.custom => customDays.clamp(1, 366),
  };
}

String _csvCell(Object? value) {
  final text = '${value ?? ''}';
  return text.contains(RegExp(r'[",\n]'))
      ? '"${text.replaceAll('"', '""')}"'
      : text;
}

/// Minimal CSV for the export action (copied to the clipboard, so no file
/// permission or share sheet is needed on any platform).
String statsCsv(List<String> header, List<List<Object?>> rows) {
  return [
    header.map(_csvCell).join(','),
    for (final row in rows) row.map(_csvCell).join(','),
  ].join('\n');
}

enum StartupGateKind { none, login, shopNoPlan, shopExpired, shopExhausted }

/// Where a cold start lands. Local login state is read first; a network
/// failure during the account sync ([syncFailed], or no subscription data
/// at all while [hasLocalSession]) never bounces the user to login/shop.
StartupGateKind startupGateOf({
  required bool initialized,
  required bool authed,
  required bool hasPlan,
  required bool expired,
  required bool trafficExhausted,
  required bool syncFailed,
  required bool hasSubscriptionData,
}) {
  if (!initialized) return StartupGateKind.none;
  if (!authed) return StartupGateKind.login;
  if (syncFailed || !hasSubscriptionData) return StartupGateKind.none;
  if (!hasPlan) return StartupGateKind.shopNoPlan;
  if (expired) return StartupGateKind.shopExpired;
  if (trafficExhausted) return StartupGateKind.shopExhausted;
  return StartupGateKind.none;
}

/// First added rule matching [domain], for the config page's rule test.
/// Only domain-shaped actions are decidable locally; GEOSITE/RULE-SET and
/// IP rules need the core, so they are skipped rather than guessed.
({String rule, String target})? matchAddedRule(
  String domain,
  Iterable<({String action, String? content, String? target})> rules,
) {
  final host = domain
      .trim()
      .toLowerCase()
      .replaceFirst(RegExp(r'^https?://'), '')
      .split('/')
      .first
      .split(':')
      .first;
  if (host.isEmpty) return null;
  for (final rule in rules) {
    final content = (rule.content ?? '').trim().toLowerCase();
    final matched = switch (rule.action.toUpperCase()) {
      'DOMAIN' => host == content,
      'DOMAIN-SUFFIX' => host == content || host.endsWith('.$content'),
      'DOMAIN-KEYWORD' => content.isNotEmpty && host.contains(content),
      'MATCH' => true,
      _ => false,
    };
    if (matched) {
      return (
        rule: content.isEmpty ? rule.action : '${rule.action},$content',
        target: rule.target ?? '',
      );
    }
  }
  return null;
}
