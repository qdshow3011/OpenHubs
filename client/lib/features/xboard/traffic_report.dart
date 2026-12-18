import 'dart:convert';

import 'package:shtong/models/models.dart';

import 'latency_report.dart';
import 'models.dart';

/// One row for the panel: cumulative up/down on one node for one day.
class TrafficReportEntry {
  const TrafficReportEntry({
    required this.serverId,
    required this.date,
    required this.uCum,
    required this.dCum,
  });

  final int serverId;

  /// `yyyy-MM-dd` in Asia/Shanghai.
  final String date;

  final int uCum;
  final int dCum;

  Map<String, Object?> toJson() => {
    'server_id': serverId,
    'date': date,
    'u_cum': uCum,
    'd_cum': dCum,
  };
}

/// The panel day of [now], in Asia/Shanghai.
String trafficReportDate(DateTime now) {
  final shanghai = now.toUtc().add(const Duration(hours: 8));
  final month = shanghai.month.toString().padLeft(2, '0');
  final day = shanghai.day.toString().padLeft(2, '0');
  return '${shanghai.year}-$month-$day';
}

/// Exits that carry no panel node; their bytes are never reported.
const _nonNodeExits = {'GLOBAL', 'DIRECT', 'REJECT'};

/// Per-connection bytes folded into cumulative per-node, per-day totals;
/// the panel keeps the highest value per device, so re-sending is safe.
class TrafficAccumulator {
  TrafficAccumulator({Map<String, Map<String, RequestTraffic>>? totals})
    : _totals = totals ?? {};

  final Map<String, Map<String, RequestTraffic>> _totals;

  final Map<String, ({RequestTraffic bytes, DateTime start, String node})>
  _lastById = {};

  List<({String node, String date, int upload, int download})> get entries {
    final rows = <({String node, String date, int upload, int download})>[];
    final nodes = _totals.keys.toList()..sort();
    for (final node in nodes) {
      final days = _totals[node]!.keys.toList()..sort();
      for (final date in days) {
        final bytes = _totals[node]![date]!;
        rows.add((
          node: node,
          date: date,
          upload: bytes.upload,
          download: bytes.download,
        ));
      }
    }
    return rows;
  }

  bool get isEmpty => _totals.values.every((days) => days.isEmpty);

  /// Folds one Core snapshot into the totals; [now]'s Shanghai date owns it.
  void observe(List<TrackerInfo> connections, DateTime now) {
    final date = trafficReportDate(now);
    final seenIds = <String>{};
    for (final connection in connections) {
      seenIds.add(connection.id);
      final chains = connection.chains;
      if (chains.isEmpty) continue;
      // mihomo chains run [node, group, parent group...]: first is the exit.
      final exit = chains.first;
      if (exit.isEmpty || _nonNodeExits.contains(exit)) continue;
      final current = (
        upload: connection.upload,
        download: connection.download,
      );
      final seen = _lastById[connection.id];
      // A reused id (new start time or exit node) is a new connection:
      // its full counters count, never a delta against the old one.
      final last =
          seen != null && seen.start == connection.start && seen.node == exit
          ? seen.bytes
          : null;
      final growth = (
        upload: last == null
            ? current.upload
            : current.upload >= last.upload
            ? current.upload - last.upload
            : current.upload,
        download: last == null
            ? current.download
            : current.download >= last.download
            ? current.download - last.download
            : current.download,
      );
      _lastById[connection.id] = (
        bytes: current,
        start: connection.start,
        node: exit,
      );
      if (growth.upload <= 0 && growth.download <= 0) continue;
      final days = _totals.putIfAbsent(exit, () => {});
      final previous = days[date] ?? (upload: 0, download: 0);
      days[date] = (
        upload: previous.upload + growth.upload,
        download: previous.download + growth.download,
      );
    }
    _lastById.removeWhere((id, _) => !seenIds.contains(id));
  }

  /// Merges restored totals in, keeping the higher value per (node, day).
  void merge(TrafficAccumulator other) {
    for (final row in other.entries) {
      final days = _totals.putIfAbsent(row.node, () => {});
      final previous = days[row.date] ?? (upload: 0, download: 0);
      days[row.date] = (
        upload: previous.upload > row.upload ? previous.upload : row.upload,
        download: previous.download > row.download
            ? previous.download
            : row.download,
      );
    }
  }

  /// Drops days the panel no longer accepts (today and the 7 days before).
  void prune(DateTime now) {
    final date = trafficReportDate(now);
    _totals.removeWhere((_, days) {
      days.removeWhere((day, _) => _daysBefore(date, day) > 7);
      return days.isEmpty;
    });
  }

  static int _daysBefore(String date, String day) {
    final current = DateTime.parse(date);
    final past = DateTime.parse(day);
    return current.difference(past).inDays;
  }

  String encode() {
    return jsonEncode({
      'totals': {
        for (final node in _totals.entries)
          node.key: {
            for (final day in node.value.entries)
              day.key: [day.value.upload, day.value.download],
          },
      },
    });
  }

  static TrafficAccumulator decode(String raw) {
    final totals = <String, Map<String, RequestTraffic>>{};
    final data = jsonDecode(raw);
    final saved = data is Map ? data['totals'] : null;
    if (saved is Map) {
      for (final node in saved.entries) {
        final days = <String, RequestTraffic>{};
        final savedDays = node.value;
        if (savedDays is Map) {
          for (final day in savedDays.entries) {
            final bytes = day.value;
            if (bytes is List && bytes.length == 2) {
              days[day.key.toString()] = (
                upload: _asInt(bytes[0]),
                download: _asInt(bytes[1]),
              );
            }
          }
        }
        if (days.isNotEmpty) totals[node.key.toString()] = days;
      }
    }
    return TrafficAccumulator(totals: totals);
  }

  static int _asInt(Object? value) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? 0;
}

/// Maps accumulated totals to panel server ids; unknown names are dropped.
List<TrafficReportEntry> mapTrafficReports({
  required TrafficAccumulator accumulator,
  required List<XboardNode> servers,
}) {
  final idsByName = serverIdsByName(servers);
  final entries = <TrafficReportEntry>[];
  for (final row in accumulator.entries) {
    final serverId = idsByName[row.node];
    if (serverId == null) continue;
    entries.add(
      TrafficReportEntry(
        serverId: serverId,
        date: row.date,
        uCum: row.upload,
        dCum: row.download,
      ),
    );
  }
  return entries;
}

/// Minimum spacing between traffic report attempts, landed or not: a
/// failing panel (or nothing mappable yet) must not be retried on
/// every 10s snapshot tick with a full server fetch each time.
const trafficReportInterval = Duration(seconds: 60);

bool trafficReportDue(DateTime? lastAttempt, DateTime now) =>
    lastAttempt == null || now.difference(lastAttempt) >= trafficReportInterval;

/// Last server list the traffic report mapped against, kept with its
/// ETag so repeat reports send If-None-Match instead of pulling the
/// full list every minute. Keyed by panel + account: another login
/// must never map against the previous account's nodes.
class TrafficServerCache {
  String? _key;
  String? _etag;
  List<XboardNode> _nodes = const [];

  String? etagFor(String key) => key == _key ? _etag : null;

  List<XboardNode> accept(
    String key, {
    required List<XboardNode> nodes,
    String? etag,
    required bool notModified,
  }) {
    if (notModified && key == _key) return _nodes;
    _key = key;
    _nodes = nodes;
    _etag = etag;
    return nodes;
  }
}
