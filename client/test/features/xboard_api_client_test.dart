import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:shtong/features/xboard/api_client.dart';
import 'package:shtong/features/xboard/latency_report.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/features/xboard/traffic_report.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _Reply = ({
  int status,
  Object? body,
  Map<String, List<String>> headers,
});

_Reply _ok(Object? data) =>
    (status: 200, body: {'status': 'success', 'data': data}, headers: const {});

_Reply _raw(int status, Object? body, [Map<String, List<String>>? headers]) =>
    (status: status, body: body, headers: headers ?? const {});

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
        _raw(404, {'status': 'fail', 'message': 'no route'});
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

({_Adapter adapter, XboardApiClient client}) _client(
  Map<String, _Reply> routes, {
  String? authData,
}) {
  final adapter = _Adapter(routes);
  final dio = Dio()..httpClientAdapter = adapter;
  return (
    adapter: adapter,
    client: XboardApiClient(
      baseUrl: 'panel.example.com/',
      dio: dio,
      authData: authData,
    ),
  );
}

class _StreamAdapter implements HttpClientAdapter {
  _StreamAdapter(
    this.chunks, {
    this.status = 200,
    this.contentType = 'text/event-stream',
  });

  final List<List<int>> chunks;
  final int status;
  final String contentType;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody(
      Stream.fromIterable([
        for (final chunk in chunks) Uint8List.fromList(chunk),
      ]),
      status,
      headers: {
        'content-type': [contentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _FailingAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    throw DioException(
      requestOptions: options,
      type: DioExceptionType.connectionError,
      message: 'socket exploded raw',
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('panel base url', () {
    test('normalize adds scheme and strips trailing slashes', () {
      expect(
        normalizePanelBaseUrl(' panel.example.com// '),
        'https://panel.example.com',
      );
      expect(
        normalizePanelBaseUrl('http://panel.example.com/'),
        'http://panel.example.com',
      );
      expect(normalizePanelBaseUrl('  '), '');
    });

    test('validity requires http(s) and a host', () {
      expect(isValidPanelBaseUrl('panel.example.com'), isTrue);
      expect(isValidPanelBaseUrl('http://127.0.0.1:8080'), isTrue);
      expect(isValidPanelBaseUrl('ftp://panel.example.com'), isFalse);
      expect(isValidPanelBaseUrl('https://'), isFalse);
      expect(isValidPanelBaseUrl(''), isFalse);
    });

    test('client exposes the normalized base url', () {
      final (:adapter, :client) = _client(const {});
      expect(client.baseUrl, 'https://panel.example.com');
      expect(adapter.requests, isEmpty);
    });
  });

  group('auth endpoints', () {
    test('login posts credentials and returns the session', () async {
      final (:adapter, :client) = _client({
        '/api/v1/passport/auth/login': _ok({
          'token': 'tok',
          'auth_data': 'Bearer abc',
          'is_admin': true,
        }),
      });
      final result = await client.login('a@example.com', 'secret');
      expect(result.token, 'tok');
      expect(result.authData, 'Bearer abc');
      expect(result.isAdmin, isTrue);
      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.data, {
        'account': 'a@example.com',
        'email': 'a@example.com',
        'password': 'secret',
      });
      expect(request.headers['Authorization'], isNull);
    });

    test('login without a token fails plainly', () async {
      final (:adapter, :client) = _client({
        '/api/v1/passport/auth/login': _ok({'token': ''}),
      });
      await expectLater(
        client.login('a@example.com', 'secret'),
        throwsA(
          isA<XboardException>().having(
            (error) => error.message,
            'message',
            'Panel login returned no token',
          ),
        ),
      );
      expect(adapter.requests, hasLength(1));
    });

    test('login failure surfaces reason and status from the body', () async {
      final (:client, adapter: _) = _client({
        '/api/v1/passport/auth/login': _raw(401, {
          'status': 'fail',
          'message': 'Invalid credentials',
          'reason': 'invalid_credentials',
        }),
      });
      await expectLater(
        client.login('a@example.com', 'wrong'),
        throwsA(
          isA<XboardException>()
              .having((error) => error.reason, 'reason', 'invalid_credentials')
              .having((error) => error.statusCode, 'statusCode', 401)
              .having(
                (error) => error.message,
                'message',
                'Invalid credentials',
              ),
        ),
      );
    });

    test('register sends no email code, invite only when present', () async {
      final (:adapter, :client) = _client({
        '/api/v1/passport/auth/register': _ok({
          'token': 'tok',
          'auth_data': 'Bearer abc',
        }),
      });
      await client.register('a@example.com', 'secret');
      expect(adapter.requests.last.data, {
        'account': 'a@example.com',
        'email': 'a@example.com',
        'password': 'secret',
      });
      await client.register('a@example.com', 'secret', inviteCode: 'INV');
      expect(adapter.requests.last.data, {
        'account': 'a@example.com',
        'email': 'a@example.com',
        'password': 'secret',
        'invite_code': 'INV',
      });
    });

    test('forget and email verify post their fields', () async {
      final (:adapter, :client) = _client({
        '/api/v1/passport/auth/forget': _ok(true),
        '/api/v1/passport/comm/sendEmailVerify': _ok(true),
      });
      await client.forget('a@example.com', '123456', 'new-secret');
      expect(adapter.requests.last.data, {
        'account': 'a@example.com',
        'email': 'a@example.com',
        'email_code': '123456',
        'sms_code': '123456',
        'password': 'new-secret',
      });
      await client.sendEmailVerify('a@example.com');
      expect(adapter.requests.last.data, {'email': 'a@example.com'});
    });
  });

  group('envelope handling', () {
    test('failure envelope surfaces the panel message', () async {
      final (:client, adapter: _) = _client({
        '/api/v1/user/info': _raw(200, {
          'status': 'fail',
          'message': 'Account banned',
        }),
      });
      await expectLater(
        client.userInfo(),
        throwsA(
          isA<XboardException>().having(
            (error) => error.toString(),
            'toString',
            'Account banned',
          ),
        ),
      );
    });

    test('non-map and list-mismatch responses are unexpected', () async {
      final (:client, adapter: _) = _client({
        '/api/v1/user/info': _raw(200, 'plain text'),
        '/api/v1/user/notice/fetch': _ok({'not': 'a list'}),
      });
      await expectLater(client.userInfo(), throwsA(isA<XboardException>()));
      await expectLater(
        client.announcements(),
        throwsA(isA<XboardException>()),
      );
    });

    test('auth header rides along once authData is set', () async {
      final (:adapter, :client) = _client({
        '/api/v1/user/info': _ok({'email': 'a@example.com'}),
      }, authData: 'Bearer abc');
      await client.userInfo();
      expect(adapter.requests.single.headers['Authorization'], 'Bearer abc');
    });
  });

  group('account endpoints', () {
    test('guest config, bootstrap, announcements and devices parse', () async {
      final (:client, adapter: _) = _client({
        '/api/v1/guest/comm/config': _ok({'app_name': 'Panel'}),
        '/api/v1/user/client/bootstrap': _ok({
          'user': {'email': 'a@example.com', 'plan_name': 'Pro'},
          'nodes': [
            {'id': 1, 'name': 'Tokyo 01', 'online': true},
          ],
        }),
        '/api/v1/user/notice/fetch': _ok([
          {'id': 7, 'title': 'Hi', 'content': 'Body'},
          'junk',
        ]),
        '/api/v1/user/client/devices': _ok([
          {'id': 'dev-1', 'name': 'Phone', 'current': true},
          'junk',
        ]),
      });
      expect((await client.guestConfig())['app_name'], 'Panel');
      final bootstrap = await client.bootstrap();
      expect(bootstrap.email, 'a@example.com');
      expect(bootstrap.nodes.single.isOnline, isTrue);
      expect((await client.announcements()).single.title, 'Hi');
      expect((await client.devices()).single.id, 'dev-1');
    });

    test('devices accepts devices and value wrappers, else empty', () async {
      final wrapped = _client({
        '/api/v1/user/client/devices': _ok({
          'devices': [
            {'id': 'dev-1'},
          ],
        }),
      });
      expect((await wrapped.client.devices()).single.id, 'dev-1');
      final valued = _client({
        '/api/v1/user/client/devices': _ok([
          {'id': 'dev-2'},
        ]),
      });
      expect((await valued.client.devices()).single.id, 'dev-2');
      final empty = _client({
        '/api/v1/user/client/devices': _ok({'other': 1}),
      });
      expect(await empty.client.devices(), isEmpty);
    });

    test('register and remove device post bool envelopes', () async {
      final (:adapter, :client) = _client({
        '/api/v1/user/client/devices/register': _ok(true),
        '/api/v1/user/client/devices/remove': _ok(true),
      });
      await client.registerDevice(deviceId: 'dev-1', platform: 'android');
      expect(adapter.requests.last.data, {
        'device_id': 'dev-1',
        'platform': 'android',
      });
      await client.removeDevice('dev-1');
      expect(adapter.requests.last.data, {'device_id': 'dev-1'});
    });

    test('device failure envelope throws the panel message', () async {
      final (:client, adapter: _) = _client({
        '/api/v1/user/client/devices/remove': _raw(200, {
          'status': 'fail',
          'message': 'Unknown device',
        }),
      });
      await expectLater(
        client.removeDevice('dev-1'),
        throwsA(isA<XboardException>()),
      );
    });

    test('user info, subscribe and stat parse', () async {
      final (:client, adapter: _) = _client({
        '/api/v1/user/info': _ok({'email': 'a@example.com', 'balance': 250}),
        '/api/v1/user/getSubscribe': _ok({
          'subscribe_url': 'https://example.invalid/sub',
          'plan': {'id': 2, 'name': 'Pro'},
        }),
        '/api/v1/user/getStat': _ok([3, '4', 5]),
      });
      expect((await client.userInfo()).balance, 250);
      expect((await client.getSubscribe()).plan?.name, 'Pro');
      expect(await client.getStat(), [3, 4, 5]);
      final empty = _client({
        '/api/v1/user/getStat': _ok({'x': 1}),
      });
      expect(await empty.client.getStat(), isEmpty);
    });

    test('servers return nodes with etag and honor not-modified', () async {
      final (:adapter, :client) = _client({
        '/api/v1/user/server/fetch': (
          status: 200,
          body: {
            'status': 'success',
            'data': [
              {'id': 1, 'name': 'Tokyo 01', 'online': true},
            ],
          },
          headers: {
            'etag': ['"v1"'],
          },
        ),
      });
      final result = await client.serverFetch(etag: '"v0"');
      expect(result.nodes.single.name, 'Tokyo 01');
      expect(result.etag, '"v1"');
      expect(result.notModified, isFalse);
      expect(adapter.requests.single.headers['If-None-Match'], '"v0"');

      final cached = _client({'/api/v1/user/server/fetch': _raw(304, '')});
      final notModified = await cached.client.serverFetch(etag: '"v1"');
      expect(notModified.notModified, isTrue);
      expect(notModified.nodes, isEmpty);
    });

    test('vpn usage parses the personal-center endpoint', () async {
      final (:adapter, :client) = _client({
        '/api/v1/user/stat/vpnUsage': _ok({
          'today': 3000,
          'month': 90000,
          'last7d': 21000,
          'last30d': 90000,
          'cycle_used': 3000,
          'quota': 214748364800,
          'remaining': 214748361800,
          'plan': 'Pro',
          'expired_at': 1799481431,
          'daily': [
            {'date': '2026-12-11', 'u': 1000, 'd': 2000, 'total': 3000},
          ],
        }),
      });
      final usage = await client.vpnUsage();
      expect(usage.today, 3000);
      expect(usage.cycleUsed, 3000);
      expect(usage.quota, 214748364800);
      expect(usage.unlimited, isFalse);
      expect(usage.daily.single.total, 3000);
      expect(adapter.requests.single.uri.path, '/api/v1/user/stat/vpnUsage');
    });
  });

  group('balance endpoints', () {
    test('balance info, recharge, payment methods and ai keys', () async {
      final (:adapter, :client) = _client({
        '/api/v1/user/balance/info': _ok({
          'balance': 1500,
          'logs': [
            {'id': 1, 'amount': 2000, 'balance_after': 2000},
          ],
        }),
        '/api/v1/user/balance/recharge': _raw(200, {
          'type': 0,
          'data': 'qr-text',
          'trade_no': 'R1',
        }),
        '/api/v1/user/balance/check': _ok(1),
        '/api/v1/user/balance/payment-methods': _ok([
          {'id': 1, 'name': 'Alipay'},
        ]),
        '/api/v1/user/ai/keys': _ok({
          'keys': [
            {'id': 7, 'name': 'app', 'enabled': true},
          ],
        }),
      });
      final info = await client.balanceInfo();
      expect(info.balance, 1500);
      expect(info.logs.single.amount, 2000);
      expect(adapter.requests.last.uri.path, '/api/v1/user/balance/info');
      final recharge = await client.recharge(5000, 1);
      expect(recharge.type, 0);
      expect(recharge.paymentCode, 'qr-text');
      expect(recharge.tradeNo, 'R1');
      expect(adapter.requests.last.data, {'amount': 5000, 'method': 1});
      final methods = await client.getPaymentMethods();
      expect(methods.single.id, 1);
      expect(
        adapter.requests.last.uri.path,
        '/api/v1/user/balance/payment-methods',
      );
      final keys = await client.aiKeys();
      expect(keys.single.id, 7);
      expect(adapter.requests.last.uri.path, '/api/v1/user/ai/keys');
      expect(await client.rechargeCheck('R1'), 1);
      expect(adapter.requests.last.uri.path, '/api/v1/user/balance/check');
      expect(adapter.requests.last.uri.queryParameters['trade_no'], 'R1');
    });
  });

  group('ticket, invite, config endpoints', () {
    test('ticket fetch, detail, save, reply and close', () async {
      final (:adapter, :client) = _client({
        '/api/v1/user/ticket/fetch': _ok([
          {'id': 4, 'subject': 'Help'},
        ]),
        '/api/v1/user/ticket/save': _ok(true),
        '/api/v1/user/ticket/reply': _ok(true),
        '/api/v1/user/ticket/close': _ok(true),
      });
      expect((await client.ticketFetch()).single.subject, 'Help');
      expect((await client.ticketDetail(4)).id, 4);
      expect(adapter.requests.last.uri.queryParameters['id'], '4');
      await client.ticketSave('Help', 1, 'body');
      expect(adapter.requests.last.data, {
        'subject': 'Help',
        'level': 1,
        'message': 'body',
      });
      await client.ticketReply(4, 'more');
      expect(adapter.requests.last.data, {'id': 4, 'message': 'more'});
      await client.ticketClose(4);
      expect(adapter.requests.last.data, {'id': 4});

      final missing = _client({'/api/v1/user/ticket/fetch': _ok([])});
      await expectLater(
        missing.client.ticketDetail(99),
        throwsA(isA<XboardException>()),
      );
    });

    test('invite fetch, invite save and reset security', () async {
      final (:client, adapter: _) = _client({
        '/api/v1/user/invite/fetch': _ok({
          'codes': [
            {'code': 'ABC'},
          ],
          'stat': [3, 1000, 200, 10, 800],
        }),
        '/api/v1/user/invite/save': _ok(true),
        '/api/v1/user/resetSecurity': _ok({
          'subscribe_url': 'https://example.invalid/new-sub',
        }),
      });
      expect((await client.inviteFetch()).codes.single.code, 'ABC');
      await client.inviteSave();
      expect(await client.resetSecurity(), 'https://example.invalid/new-sub');
      final valued = _client({
        '/api/v1/user/resetSecurity': _ok('https://example.invalid/v'),
      });
      expect(await valued.client.resetSecurity(), 'https://example.invalid/v');
    });

    test('app config v2 parses, defaults and fails plainly', () async {
      final (:client, adapter: _) = _client({
        '/api/v2/client/app/getConfig': _ok({
          'app_name': 'Panel',
          'features': {'register': false},
        }),
      });
      final config = await client.appConfigV2();
      expect(config.appName, 'Panel');
      expect(config.registerEnabled, isFalse);

      final empty = _client({'/api/v2/client/app/getConfig': _ok('not a map')});
      expect((await empty.client.appConfigV2()).appName, '');

      final failed = _client({
        '/api/v2/client/app/getConfig': _raw(200, {
          'status': 'fail',
          'message': 'No config',
        }),
      });
      await expectLater(
        failed.client.appConfigV2(),
        throwsA(isA<XboardException>()),
      );

      final junk = _client({
        '/api/v2/client/app/getConfig': _raw(200, 'plain'),
      });
      await expectLater(
        junk.client.appConfigV2(),
        throwsA(isA<XboardException>()),
      );
    });
  });

  group('subscription fetch', () {
    test(
      'sends the flclash user agent and parses the traffic header',
      () async {
        final (:adapter, :client) = _client({
          '/sub': _raw(200, 'proxies: []', {
            'subscription-userinfo': [
              'upload=10; download=20; total=1000; expire=1893456000',
            ],
          }),
        });
        final result = await client.fetchSubscription(
          'https://panel.example.com/sub',
        );
        expect(result.body, 'proxies: []');
        expect(result.info.upload, 10);
        expect(result.info.download, 20);
        expect(result.info.total, 1000);
        expect(result.info.expire, 1893456000);
        expect(
          adapter.requests.single.headers['User-Agent'],
          xboardSubscriptionUserAgent,
        );
      },
    );

    test('empty subscription body fails plainly', () async {
      final (:client, adapter: _) = _client({'/sub': _raw(200, '')});
      await expectLater(
        client.fetchSubscription('https://panel.example.com/sub'),
        throwsA(
          isA<XboardException>().having(
            (error) => error.message,
            'message',
            'Empty subscription',
          ),
        ),
      );
    });
  });

  group('ai key test url and stream parsing', () {
    test('models uri keeps the v1 segment with or without slash', () {
      expect(
        aiModelsUri('https://aaa.getopenhubs.com/api/ai/v1').toString(),
        'https://aaa.getopenhubs.com/api/ai/v1/models',
      );
      expect(
        aiModelsUri('https://aaa.getopenhubs.com/api/ai/v1/').toString(),
        'https://aaa.getopenhubs.com/api/ai/v1/models',
      );
    });

    test('malformed stream lines yield null, never throw', () {
      expect(aiChatStreamDelta('data: {not json'), isNull);
      expect(aiChatStreamDelta('data: [DONE]'), isNull);
      expect(
        aiChatStreamDelta('data: {"choices":[{"delta":{"content":"hi"}}]}'),
        'hi',
      );
    });

    test('stream error and generated detection', () {
      expect(
        aiChatStreamError('data: {"error":{"message":"quota gone"}}'),
        'quota gone',
      );
      expect(aiChatStreamError('data: {"choices":[]}'), isNull);
      expect(
        aiChatStreamGenerated('data: {"usage":{"total_tokens":9}}'),
        isTrue,
      );
      expect(
        aiChatStreamGenerated(
          'data: {"choices":[{"finish_reason":"stop","delta":{}}]}',
        ),
        isTrue,
      );
      expect(aiChatStreamGenerated('data: [DONE]'), isFalse);
    });

    test('reportLatency chunks past the panel batch cap', () async {
      final (:adapter, :client) = _client({
        '/api/v1/user/servers/report-latency': _ok({'accepted': 500}),
      });
      await client.reportLatency([
        for (var i = 0; i < 1100; i++)
          LatencyReportEntry(
            serverId: i,
            delayMs: 10,
            status: 'ok',
            testedAt: 1790000000,
          ),
      ]);
      expect(adapter.requests, hasLength(3));
      final sizes = [
        for (final request in adapter.requests)
          ((request.data as Map)['results'] as List).length,
      ];
      expect(sizes, [500, 500, 100]);
    });
  });
  group('plan5 envelope shapes and ai stream', () {
    const entry = TrafficReportEntry(
      serverId: 1,
      date: '2026-12-14',
      uCum: 10,
      dCum: 20,
    );

    test(
      'traffic report accepts a success envelope sent as a string',
      () async {
        final (:client, adapter: _) = _client({
          '/api/v1/user/servers/report-traffic': _raw(
            200,
            '{"status":"success","message":"操作成功",'
            '"data":{"accepted":1,"skipped":0,"servers":[1]}}',
          ),
        });
        final result = await client.reportTraffic(
          deviceKey: 'dev-1',
          entries: const [entry],
        );
        expect(result['accepted'], 1);
      },
    );

    test('traffic report recovers junk-prefixed JSON on HTTP 200', () async {
      final (:client, adapter: _) = _client({
        '/api/v1/user/servers/report-traffic': _raw(
          200,
          'Deprecated: something on line 1\n'
          '{"status":"success","message":"操作成功","data":{"accepted":2}}',
          {
            'content-type': ['application/json; charset=utf-8'],
          },
        ),
      });
      final result = await client.reportTraffic(
        deviceKey: 'dev-1',
        entries: const [entry],
      );
      expect(result['accepted'], 2);
    });

    test('status-missing data envelope and bare list are accepted', () async {
      final (:client, adapter: _) = _client({
        '/api/v1/user/servers/report-traffic': _raw(200, {
          'data': {'accepted': 3},
        }),
        '/api/v1/user/notice/fetch': _raw(200, '[{"id":1,"title":"hi"}]'),
      });
      final result = await client.reportTraffic(
        deviceKey: 'dev-1',
        entries: const [entry],
      );
      expect(result['accepted'], 3);
      expect((await client.announcements()).single.title, 'hi');
    });

    test('true failure carries the real reason', () async {
      final (:client, adapter: _) = _client({
        '/api/v1/user/servers/report-traffic': _raw(200, {
          'status': 'fail',
          'message': 'device_key 不合法',
        }),
      });
      await expectLater(
        client.reportTraffic(deviceKey: 'dev-1', entries: const [entry]),
        throwsA(
          isA<XboardException>().having(
            (error) => error.message,
            'message',
            'device_key 不合法',
          ),
        ),
      );
      expect(
        xboardExceptionFromBody(<dynamic, dynamic>{
          'errors': {
            'reports': ['reports 不能为空'],
          },
        }, statusCode: 422).message,
        'reports 不能为空',
      );
      expect(
        xboardExceptionFromBody({
          'error': {'message': 'quota gone'},
        }, statusCode: 403).message,
        'quota gone',
      );
      expect(
        xboardExceptionFromBody({'status': 'fail'}, statusCode: 200).message,
        contains('status: fail'),
      );
      expect(
        xboardExceptionFromBody('Unauthenticated.', statusCode: 401).message,
        contains('重新登录'),
      );
      expect(
        xboardExceptionFromBody(
          '<html><body>Bad Gateway</body></html>',
          statusCode: 502,
        ).message,
        contains('Bad Gateway'),
      );
      // Laravel's HTML 404 page: title text only, never the inline
      // normalize.css from its <style> block.
      final notFound = xboardExceptionFromBody(
        '<!DOCTYPE html><html><head><title>Not Found</title>'
        '<style>/*! normalize.css v8.0.1 */html{line-height:1.15}</style>'
        '</head><body><h1>404</h1></body></html>',
        statusCode: 404,
      ).message;
      expect(notFound, contains('HTTP 404'));
      expect(notFound, contains('Not Found'));
      expect(notFound, isNot(contains('normalize.css')));
      expect(notFound, isNot(contains('<')));
    });

    test(
      'auth header gains the Bearer prefix and empty base url defaults',
      () async {
        final (:adapter, :client) = _client({
          '/api/v1/user/info': _ok({'email': 'a@example.com'}),
        }, authData: 'raw-token');
        await client.userInfo();
        expect(
          adapter.requests.single.headers['Authorization'],
          'Bearer raw-token',
        );
        expect(XboardApiClient(baseUrl: '  ').baseUrl, defaultPanelBaseUrl);
        expect(client.hasAuth, isTrue);
      },
    );

    test('ai stream decodes Uint8List chunks split mid-character', () async {
      final bytes = utf8.encode(
        'data: {"choices":[{"delta":{"content":"你"}}]}\n'
        'data: {"choices":[{"delta":{"content":"好"}}]}\n'
        'data: [DONE]\n',
      );
      final adapter = _StreamAdapter([bytes.sublist(0, 40), bytes.sublist(40)]);
      final client = XboardApiClient(
        baseUrl: 'panel.example.com',
        dio: Dio()..httpClientAdapter = adapter,
        authData: 'Bearer t',
      );
      final deltas = await client
          .aiChatStream(
            model: 'm',
            messages: const [XboardAiChatMessage(role: 'user', content: 'hi')],
          )
          .toList();
      expect(deltas.map((event) => event.delta ?? '').join(), '你好');
      expect(adapter.requests.single.headers['Authorization'], 'Bearer t');
    });

    test('ai stream yields content from a relabeled JSON 200', () async {
      final adapter = _StreamAdapter([
        utf8.encode(
          '{"status":"success","message":"操作成功","data":'
          '{"choices":[{"message":{"content":"pong"}}]}}',
        ),
      ], contentType: 'application/json; charset=utf-8');
      final client = XboardApiClient(
        baseUrl: 'panel.example.com',
        dio: Dio()..httpClientAdapter = adapter,
      );
      expect(
        await client
            .aiChatStream(
              messages: const [
                XboardAiChatMessage(role: 'user', content: 'ping'),
              ],
            )
            .map((event) => event.delta ?? '')
            .join(),
        'pong',
      );
    });

    test('ai stream errors are readable, never raw exceptions', () async {
      final denied = XboardApiClient(
        baseUrl: 'panel.example.com',
        dio: Dio()
          ..httpClientAdapter = _StreamAdapter(
            [utf8.encode('{"status":"fail","message":"余额不足"}')],
            status: 403,
            contentType: 'application/json; charset=utf-8',
          ),
      );
      await expectLater(
        denied.aiChatStream(messages: const []).toList(),
        throwsA(
          isA<XboardException>().having(
            (error) => error.message,
            'message',
            '余额不足',
          ),
        ),
      );
      final offline = XboardApiClient(
        baseUrl: 'panel.example.com',
        dio: Dio()..httpClientAdapter = _FailingAdapter(),
      );
      await expectLater(
        offline.aiChatStream(messages: const []).toList(),
        throwsA(
          isA<XboardException>().having(
            (error) => error.message,
            'message',
            contains('检查网络'),
          ),
        ),
      );
      await expectLater(
        offline.aiChat(messages: const []),
        throwsA(isA<XboardException>()),
      );
    });
  });

  group('aiImageFailureOf', () {
    DioException dio(DioExceptionType type, {Object? error}) => DioException(
      requestOptions: RequestOptions(path: '/api/v1/user/ai/images'),
      type: type,
      error: error,
    );

    test('connection failures split from receive timeouts', () {
      expect(
        aiImageFailureOf(dio(DioExceptionType.connectionTimeout)),
        AiImageFailure.connection,
      );
      expect(
        aiImageFailureOf(dio(DioExceptionType.connectionError)),
        AiImageFailure.connection,
      );
      expect(
        aiImageFailureOf(dio(DioExceptionType.receiveTimeout)),
        AiImageFailure.receiveTimeout,
      );
    });

    test('panel answers and other errors stay other', () {
      expect(
        aiImageFailureOf(dio(DioExceptionType.badResponse)),
        AiImageFailure.other,
      );
      expect(
        aiImageFailureOf(const XboardException('insufficient balance')),
        AiImageFailure.other,
      );
    });
  });

  group('server groups', () {
    test('fetch reads groups and selected_group_ids', () async {
      final (:adapter, :client) = _client({
        '/api/v1/user/client/groups': _raw(200, {
          'data': {
            'groups': [
              {
                'id': 2,
                'name': 'kaisheng',
                'server_count': 12,
                'selected': false,
              },
              {'id': 4, 'name': 'Family', 'server_count': 3, 'selected': true},
            ],
            'selected_group_ids': [4, 99],
            'group_id': 2,
          },
        }),
      }, authData: 'Bearer tok');
      final result = await client.serverGroups();
      expect(result.groups.map((group) => group.name), ['kaisheng', 'Family']);
      expect(result.groups.first.serverCount, 12);
      expect(result.selected, [4]);
      expect(result.groupId, 2);
      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.headers['Authorization'], 'Bearer tok');
    });

    test('fetch falls back to per-group selected flags', () async {
      final (:adapter, :client) = _client({
        '/api/v1/user/client/groups': _ok({
          'groups': [
            {'id': '3', 'name': 'kaisheng', 'selected': true},
            {'id': 5, 'name': 'Family', 'selected': false},
          ],
          'group_id': null,
        }),
      });
      final result = await client.serverGroups();
      expect(result.selected, [3]);
      expect(result.groupId, isNull);
      expect(adapter.requests.single.method, 'GET');
    });

    test('save posts group_ids and returns the echoed payload', () async {
      final (:adapter, :client) = _client({
        '/api/v1/user/client/groups': _ok({
          'groups': [
            {'id': 2, 'name': 'kaisheng', 'server_count': 12, 'selected': true},
            {'id': 4, 'name': 'Family', 'server_count': 3, 'selected': true},
          ],
          'selected_group_ids': [2, 4],
          'group_id': 2,
        }),
      }, authData: 'Bearer tok');
      final result = await client.saveServerGroups([2, 4]);
      expect(result.selected, [2, 4]);
      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.data, {
        'group_ids': [2, 4],
        'node_ids': null,
      });
      expect(request.headers['Authorization'], 'Bearer tok');
    });

    test('save accepts an empty selection', () async {
      final (:adapter, :client) = _client({
        '/api/v1/user/client/groups': _ok({
          'groups': [
            {
              'id': 2,
              'name': 'kaisheng',
              'server_count': 12,
              'selected': false,
            },
          ],
          'selected_group_ids': <int>[],
          'group_id': 2,
        }),
      });
      final result = await client.saveServerGroups([]);
      expect(result.selected, isEmpty);
      expect(adapter.requests.single.data, {
        'group_ids': <int>[],
        'node_ids': null,
      });
    });

    test('fetch reads nodes, node_count and selected_node_ids', () async {
      final (:client, adapter: _) = _client({
        '/api/v1/user/client/groups': _ok({
          'groups': [
            {
              'id': 2,
              'name': 'kaisheng',
              'node_count': 2,
              'selected': true,
              'nodes': [
                {'id': 11, 'name': 'Tokyo 01', 'selected': true},
                {'id': 12, 'name': 'HK 01', 'selected': false},
              ],
            },
            {
              'id': 4,
              'name': 'Family',
              'node_count': 1,
              'selected': false,
              'nodes': [
                {'id': 21, 'name': 'Osaka 01', 'selected': true},
              ],
            },
          ],
          'selected_group_ids': [2],
          'selected_node_ids': [11, 99],
          'group_id': 2,
        }),
      });
      final result = await client.serverGroups();
      expect(result.groups.first.nodeCount, 2);
      expect(result.groups.first.nodes.map((node) => node.name), [
        'Tokyo 01',
        'HK 01',
      ]);
      expect(result.selected, [2]);
      expect(result.selectedNodeIds, [11]);
    });

    test('a null selected_node_ids means every picked-group node', () async {
      final (:client, adapter: _) = _client({
        '/api/v1/user/client/groups': _ok({
          'groups': [
            {
              'id': 2,
              'name': 'kaisheng',
              'node_count': 2,
              'selected': true,
              'nodes': [
                {'id': 11, 'name': 'Tokyo 01', 'selected': true},
                {'id': 12, 'name': 'HK 01', 'selected': true},
              ],
            },
            {
              'id': 4,
              'name': 'Family',
              'node_count': 1,
              'selected': false,
              'nodes': [
                {'id': 21, 'name': 'Osaka 01', 'selected': true},
              ],
            },
          ],
          'selected_group_ids': [2],
          'selected_node_ids': null,
          'group_id': 2,
        }),
      });
      final result = await client.serverGroups();
      expect(result.selected, [2]);
      expect(result.selectedNodeIds, [11, 12]);
    });

    test('save posts explicit node_ids for a partial pick', () async {
      final (:adapter, :client) = _client({
        '/api/v1/user/client/groups': _ok({
          'groups': [
            {
              'id': 2,
              'name': 'kaisheng',
              'node_count': 2,
              'selected': true,
              'nodes': [
                {'id': 11, 'name': 'Tokyo 01', 'selected': true},
                {'id': 12, 'name': 'HK 01', 'selected': false},
              ],
            },
          ],
          'selected_group_ids': [2],
          'selected_node_ids': [11],
          'group_id': 2,
        }),
      });
      final result = await client.saveServerGroups([2], nodeIds: [11]);
      expect(result.selectedNodeIds, [11]);
      expect(adapter.requests.single.data, {
        'group_ids': [2],
        'node_ids': [11],
      });
    });

    test('nodeIdsForSave is null only for a full pick', () {
      const groups = [
        XboardServerGroup(
          id: 2,
          nodes: [XboardServerGroupNode(id: 11), XboardServerGroupNode(id: 12)],
        ),
        XboardServerGroup(id: 4, nodes: [XboardServerGroupNode(id: 21)]),
      ];
      expect(
        XboardServerGroups.nodeIdsForSave(
          groups: groups,
          selectedGroupIds: {2},
          selectedNodeIds: {11, 12},
        ),
        isNull,
      );
      expect(
        XboardServerGroups.nodeIdsForSave(
          groups: groups,
          selectedGroupIds: {2, 4},
          selectedNodeIds: {11, 12, 21},
        ),
        isNull,
      );
      expect(
        XboardServerGroups.nodeIdsForSave(
          groups: groups,
          selectedGroupIds: {2},
          selectedNodeIds: {11},
        ),
        [11],
      );
      expect(
        XboardServerGroups.nodeIdsForSave(
          groups: groups,
          selectedGroupIds: {2},
          selectedNodeIds: {},
        ),
        isEmpty,
      );
      expect(
        XboardServerGroups.nodeIdsForSave(
          groups: groups,
          selectedGroupIds: {},
          selectedNodeIds: {11, 12},
        ),
        isEmpty,
      );
    });

    test('a 422 answer throws the panel message', () async {
      final (:client, adapter: _) = _client({
        '/api/v1/user/client/groups': _raw(422, {
          'status': 'fail',
          'message': 'group does not exist',
        }),
      });
      await expectLater(
        client.saveServerGroups([99]),
        throwsA(
          isA<XboardException>().having(
            (error) => error.message,
            'message',
            'group does not exist',
          ),
        ),
      );
    });

    test('a 403 answer throws instead of returning empty groups', () async {
      final (:client, adapter: _) = _client({
        '/api/v1/user/client/groups': _raw(403, {
          'status': 'fail',
          'message': 'unauthenticated',
        }),
      });
      await expectLater(client.serverGroups(), throwsA(isA<XboardException>()));
    });
  });
}
