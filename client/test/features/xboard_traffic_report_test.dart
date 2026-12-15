import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:shtong/features/xboard/api_client.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/features/xboard/traffic_report.dart';
import 'package:shtong/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

TrackerInfo _connection({
  required String id,
  int upload = 0,
  int download = 0,
  DateTime? start,
  List<String> chains = const ['🇯🇵 日本 I2', 'BestHubs', 'GLOBAL'],
}) {
  return TrackerInfo(
    id: id,
    upload: upload,
    download: download,
    start: start ?? DateTime.utc(2026, 12, 11, 10),
    metadata: const Metadata(),
    chains: chains,
    rule: 'MATCH',
    rulePayload: '',
  );
}

XboardNode _node({required int id, required String name, int sort = 0}) {
  return XboardNode(id: id, name: name, sort: sort);
}

void main() {
  group('trafficReportDate', () {
    test('uses Asia/Shanghai, so 16:00 UTC is the next day', () {
      expect(trafficReportDate(DateTime.utc(2026, 12, 11, 16)), '2026-12-12');
      expect(
        trafficReportDate(DateTime.utc(2026, 12, 11, 15, 59)),
        '2026-12-11',
      );
    });
  });

  group('TrafficAccumulator', () {
    test('counts each connection once across snapshots', () {
      final accumulator = TrafficAccumulator();
      final now = DateTime.utc(2026, 12, 11, 10);
      accumulator.observe([
        _connection(id: 'c1', upload: 100, download: 1000),
      ], now);
      accumulator.observe([
        _connection(id: 'c1', upload: 150, download: 1800),
      ], now);
      expect(accumulator.entries, [
        (node: '🇯🇵 日本 I2', date: '2026-12-11', upload: 150, download: 1800),
      ]);
    });

    test(
      'closed connections keep their counted bytes and are not recounted',
      () {
        final accumulator = TrafficAccumulator();
        final now = DateTime.utc(2026, 12, 11, 10);
        accumulator.observe([
          _connection(id: 'c1', upload: 100, download: 1000),
          _connection(id: 'c2', upload: 50, download: 500),
        ], now);
        accumulator.observe([
          _connection(id: 'c1', upload: 120, download: 1200),
        ], now);
        accumulator.observe([], now);
        expect(accumulator.entries, [
          (node: '🇯🇵 日本 I2', date: '2026-12-11', upload: 170, download: 1700),
        ]);
      },
    );

    test('a restart that resets Core counters counts the new bytes', () {
      final accumulator = TrafficAccumulator();
      final now = DateTime.utc(2026, 12, 11, 10);
      accumulator.observe([
        _connection(id: 'c1', upload: 1000, download: 9000),
      ], now);
      accumulator.observe([
        _connection(id: 'c1', upload: 10, download: 90),
      ], now);
      expect(accumulator.entries.single.upload, 1010);
      expect(accumulator.entries.single.download, 9090);
    });

    test('direct and selector chains are skipped', () {
      final accumulator = TrafficAccumulator();
      final now = DateTime.utc(2026, 12, 11, 10);
      accumulator.observe([
        _connection(id: 'c1', chains: ['DIRECT']),
        _connection(id: 'c2', chains: ['DIRECT', 'GLOBAL']),
        _connection(id: 'c3', chains: []),
        _connection(id: 'c4', upload: 7, download: 8),
      ], now);
      expect(accumulator.entries, [
        (node: '🇯🇵 日本 I2', date: '2026-12-11', upload: 7, download: 8),
      ]);
    });

    test('a reused connection id counts as a new connection', () {
      final accumulator = TrafficAccumulator();
      final now = DateTime.utc(2026, 12, 11, 10);
      accumulator.observe([
        _connection(id: 'c1', upload: 100, download: 1000),
      ], now);
      // Same id, later start: core recycled it for a fresh connection.
      accumulator.observe([
        _connection(
          id: 'c1',
          upload: 40,
          download: 400,
          start: DateTime.utc(2026, 12, 11, 10, 5),
        ),
      ], now);
      expect(accumulator.entries.single.upload, 140);
      expect(accumulator.entries.single.download, 1400);
    });

    test('encode and decode round-trip, merge keeps the higher value', () {
      final accumulator = TrafficAccumulator();
      final now = DateTime.utc(2026, 12, 11, 10);
      accumulator.observe([
        _connection(id: 'c1', upload: 100, download: 1000),
      ], now);
      final restored = TrafficAccumulator.decode(accumulator.encode());
      expect(restored.entries, accumulator.entries);
      final other = TrafficAccumulator();
      other.observe([_connection(id: 'c1', upload: 60, download: 600)], now);
      other.merge(restored);
      expect(other.entries.single.upload, 100);
      expect(other.entries.single.download, 1000);
    });

    test('prune drops days the panel no longer accepts', () {
      final accumulator = TrafficAccumulator();
      accumulator.observe([
        _connection(id: 'c1', upload: 1, download: 1),
      ], DateTime.utc(2026, 12, 3, 10));
      accumulator.observe([
        _connection(id: 'c2', upload: 2, download: 2),
      ], DateTime.utc(2026, 12, 11, 10));
      accumulator.prune(DateTime.utc(2026, 12, 11, 10));
      expect(accumulator.entries, [
        (node: '🇯🇵 日本 I2', date: '2026-12-11', upload: 2, download: 2),
      ]);
    });
  });

  group('mapTrafficReports', () {
    test('maps names to ids and drops unknown names', () {
      final accumulator = TrafficAccumulator();
      final now = DateTime.utc(2026, 12, 11, 10);
      accumulator.observe([
        _connection(id: 'c1', upload: 10, download: 20),
        _connection(
          id: 'c2',
          upload: 30,
          download: 40,
          chains: ['大阪-01', 'BestHubs'],
        ),
        _connection(
          id: 'c3',
          upload: 50,
          download: 60,
          chains: ['ghost', 'BestHubs'],
        ),
      ], now);
      final entries = mapTrafficReports(
        accumulator: accumulator,
        servers: [
          _node(id: 19, name: '🇯🇵 日本 I2', sort: 2),
          _node(id: 176, name: '大阪-01', sort: 1),
        ],
      );
      expect(entries, [
        isA<TrafficReportEntry>()
            .having((e) => e.serverId, 'serverId', 176)
            .having((e) => e.date, 'date', '2026-12-11')
            .having((e) => e.uCum, 'uCum', 30)
            .having((e) => e.dCum, 'dCum', 40),
        isA<TrafficReportEntry>()
            .having((e) => e.serverId, 'serverId', 19)
            .having((e) => e.uCum, 'uCum', 10)
            .having((e) => e.dCum, 'dCum', 20),
      ]);
    });

    test('deduped names map to the numbered server', () {
      final accumulator = TrafficAccumulator();
      final now = DateTime.utc(2026, 12, 11, 10);
      accumulator.observe([
        _connection(
          id: 'c1',
          upload: 5,
          download: 6,
          chains: ['🇯🇵 日本 I2 #2', 'BestHubs'],
        ),
      ], now);
      final entries = mapTrafficReports(
        accumulator: accumulator,
        servers: [
          _node(id: 19, name: '🇯🇵 日本 I2', sort: 1),
          _node(id: 97, name: '🇯🇵 日本 I2', sort: 2),
        ],
      );
      expect(entries.single.serverId, 97);
    });
  });

  group('panel client', () {
    test('reportTraffic posts cumulative rows with the device key', () async {
      final adapter = _Adapter({
        '/api/v1/user/servers/report-traffic': _ok({
          'accepted': 1,
          'skipped': 0,
          'servers': [19],
        }),
      });
      final dio = Dio()..httpClientAdapter = adapter;
      final client = XboardApiClient(
        baseUrl: 'panel.example.com/',
        dio: dio,
        authData: 'Bearer token',
      );
      await client.reportTraffic(
        deviceKey: 'device-1',
        entries: [
          const TrafficReportEntry(
            serverId: 19,
            date: '2026-12-11',
            uCum: 10,
            dCum: 20,
          ),
        ],
      );
      final request = adapter.requests.single;
      expect(request.uri.path, '/api/v1/user/servers/report-traffic');
      final body = request.data as Map<String, Object?>;
      expect(body['device_key'], 'device-1');
      expect(body['reports'], [
        {'server_id': 19, 'date': '2026-12-11', 'u_cum': 10, 'd_cum': 20},
      ]);
    });

    test('reportTraffic chunks past the panel batch cap', () async {
      final adapter = _Adapter({
        '/api/v1/user/servers/report-traffic': _ok({'accepted': 200}),
      });
      final dio = Dio()..httpClientAdapter = adapter;
      final client = XboardApiClient(
        baseUrl: 'panel.example.com/',
        dio: dio,
        authData: 'Bearer x',
      );
      await client.reportTraffic(
        deviceKey: 'device-1',
        entries: [
          for (var i = 0; i < 450; i++)
            TrafficReportEntry(
              serverId: i,
              date: '2026-12-11',
              uCum: 1,
              dCum: 2,
            ),
        ],
      );
      expect(adapter.requests, hasLength(3));
      final sizes = [
        for (final request in adapter.requests)
          ((request.data as Map)['reports'] as List).length,
      ];
      expect(sizes, [200, 200, 50]);
    });

    test('vpnUsageByNode parses rows and the no-data flag', () async {
      final adapter = _Adapter({
        '/api/v1/user/stat/vpnUsageByNode': _ok({
          'range': '30d',
          'total': 100,
          'reported_nodes': 1,
          'nodes': [
            {
              'id': 19,
              'name': '🇯🇵 日本 I2',
              'type': 'trojan',
              'upload': 40,
              'download': 60,
              'total': 100,
              'has_data': true,
            },
            {
              'id': 176,
              'name': '大阪-01',
              'type': 'vless',
              'upload': 0,
              'download': 0,
              'total': 0,
              'has_data': false,
            },
          ],
        }),
      });
      final dio = Dio()..httpClientAdapter = adapter;
      final client = XboardApiClient(
        baseUrl: 'panel.example.com/',
        dio: dio,
        authData: 'Bearer token',
      );
      final byNode = await client.vpnUsageByNode();
      expect(byNode.total, 100);
      expect(byNode.reportedNodes, 1);
      expect(byNode.nodes.first.hasData, isTrue);
      expect(byNode.nodes.last.hasData, isFalse);
      expect(byNode.nodes.last.total, 0);
      expect(adapter.requests.single.uri.queryParameters['range'], '30d');
    });
  });

  group('traffic report backoff and server cache', () {
    test('an attempt spaces the next try by the full interval', () {
      final attempt = DateTime.utc(2026, 12, 15, 3);
      expect(trafficReportDue(null, attempt), isTrue);
      expect(
        trafficReportDue(attempt, attempt.add(const Duration(seconds: 10))),
        isFalse,
      );
      expect(
        trafficReportDue(attempt, attempt.add(const Duration(seconds: 59))),
        isFalse,
      );
      expect(
        trafficReportDue(attempt, attempt.add(trafficReportInterval)),
        isTrue,
      );
    });

    test('etag is offered only for the same panel and account', () {
      final cache = TrafficServerCache();
      final nodes = [_node(id: 1, name: 'node-a')];
      expect(cache.etagFor('panel\nauth-a'), isNull);
      expect(
        cache.accept(
          'panel\nauth-a',
          nodes: nodes,
          etag: '"v1"',
          notModified: false,
        ),
        nodes,
      );
      expect(cache.etagFor('panel\nauth-a'), '"v1"');
      expect(cache.etagFor('panel\nauth-b'), isNull);
      expect(
        cache.accept('panel\nauth-a', nodes: const [], notModified: true),
        nodes,
      );
    });
  });
}

typedef _Reply = ({
  int status,
  Object? body,
  Map<String, List<String>> headers,
});

_Reply _ok(Object? data) =>
    (status: 200, body: {'status': 'success', 'data': data}, headers: const {});

class _Adapter implements HttpClientAdapter {
  _Adapter(this.routes);

  final Map<String, _Reply> routes;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final reply =
        routes[options.uri.path] ??
        (
          status: 404,
          body: {'status': 'fail', 'message': 'no route'},
          headers: const <String, List<String>>{},
        );
    final body = reply.body;
    return ResponseBody.fromString(
      body is String ? body : jsonEncode(body),
      reply.status,
      headers: {
        'content-type': [
          body is String ? 'text/plain' : 'application/json; charset=utf-8',
        ],
        ...reply.headers,
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
