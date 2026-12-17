import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shtong/features/xboard/ai_skydive_remote.dart';
import 'package:shtong/features/xboard/ai_skydive_view.dart';

class FakeSocket implements AiSkydiveRemoteSocket {
  FakeSocket(this.onSend) {
    scheduleMicrotask(
      () => emit({'kind': 'challenge', 'nonce': 'nonce-1', 'paired': true}),
    );
  }

  final Map<String, Object?>? Function(Map<String, Object?> message) onSend;
  final _controller = StreamController<String>();
  final sent = <Map<String, Object?>>[];
  var closed = false;

  void emit(Map<String, Object?> message) {
    if (!_controller.isClosed) _controller.add(jsonEncode(message));
  }

  void drop() => _controller.close();

  @override
  Stream<String> get messages => _controller.stream;

  @override
  void send(String text) {
    final message = (jsonDecode(text) as Map).cast<String, Object?>();
    sent.add(message);
    final reply = onSend(message);
    if (reply != null) scheduleMicrotask(() => emit(reply));
  }

  @override
  Future<void> close() async {
    closed = true;
    await _controller.close();
  }
}

Map<String, Object?> readyReply() => {
  'kind': 'ready',
  'name': '办公室台式机',
  'platform': 'windows',
  'screen': {'width': 1920, 'height': 1080},
  'permissions': {'screen': true, 'control': true},
  'dry_run': false,
};

void main() {
  group('skydive remote protocol codec', () {
    test('token proof is HMAC-SHA256 hex of nonce keyed by token', () {
      // Independently computed: HMAC_SHA256("tok", "nonce-1").
      expect(
        aiSkydiveTokenProof('tok', 'nonce-1'),
        '508ba4f8d25f9566d9e93b81c7bab20d749290cde01d1cf547e5dfe9f45b0b57',
      );
    });

    test('encode/decode round trip and garbage tolerance', () {
      final raw = aiSkydiveEncodeRemoteMessage('pair', {'code': '123-456'});
      expect(aiSkydiveDecodeRemoteMessage(raw), {
        'kind': 'pair',
        'code': '123-456',
      });
      expect(aiSkydiveDecodeRemoteMessage('not json'), isNull);
      expect(aiSkydiveDecodeRemoteMessage(42), isNull);
    });

    test('agent errors become plain language', () {
      expect(
        aiSkydiveRemoteErrorText('pairing_failed: wrong code'),
        contains('配对码不对'),
      );
      expect(
        aiSkydiveRemoteErrorText('unauthorized: bad token proof'),
        contains('重新配对'),
      );
      expect(aiSkydiveRemoteErrorText('busy: x'), contains('另一个客户端'));
    });

    test('health label distinguishes pairing states', () {
      final health = {
        'ok': true,
        'service': 'skydive-agent',
        'name': 'PC',
        'platform': 'windows',
        'paired': true,
        'dry_run': false,
      };
      expect(
        aiSkydiveHealthLabel(health, hasToken: true),
        contains('已配对，可远程执行'),
      );
      expect(aiSkydiveHealthLabel(health, hasToken: false), contains('重新配对'));
      expect(
        aiSkydiveHealthLabel({...health, 'paired': false}, hasToken: false),
        contains('尚未配对'),
      );
      expect(
        aiSkydiveHealthLabel({'ok': true}, hasToken: false),
        contains('不是 Skydive 代理'),
      );
    });

    test('action payload whitelists fields, never forwards waivers', () {
      final payload = aiSkydiveRemoteActionPayload(
        {
          'type': 'confirm_needed',
          'x': 500,
          'y': 250,
          'text': 'hi',
          'skip_confirm': true,
          'auto_confirm': true,
          'reason': 'internal',
        },
        effectiveType: 'click',
        confirmed: true,
        dryRun: false,
      );
      expect(payload['type'], 'click');
      expect(payload['coordinate_space'], 'normalized_0_1000');
      expect(payload['confirmed'], true);
      expect(payload.containsKey('skip_confirm'), isFalse);
      expect(payload.containsKey('auto_confirm'), isFalse);
      expect(payload.containsKey('reason'), isFalse);
    });

    test('tokens decode separately from targets', () {
      expect(aiSkydiveDecodeTokens('{"remote-1":"tok","remote-2":""}'), {
        'remote-1': 'tok',
      });
      expect(aiSkydiveDecodeTokens('broken'), isEmpty);
    });
  });

  group('skydive remote session state machine', () {
    test('pair then hello with proof, screenshot, action, stop', () async {
      late FakeSocket socket;
      socket = FakeSocket((message) {
        return switch (message['kind']) {
          'pair' => {'kind': 'paired', 'token': 'tok'},
          'hello' => readyReply(),
          'screenshot' => {
            'kind': 'screenshot',
            'png_base64': base64Encode([1, 2, 3]),
          },
          'action' => {'kind': 'action_result', 'ok': true, 'error': null},
          'stop' => {'kind': 'stopped'},
          _ => {'kind': 'error', 'error': 'unknown'},
        };
      });
      final session = await AiSkydiveRemoteSession.connect(
        address: '192.168.1.20',
        port: 8765,
        pairCode: '123-456',
        socketFactory: (_) async => socket,
      );
      expect(session.token, 'tok');
      expect(session.ready.name, '办公室台式机');
      expect(session.ready.width, 1920);
      expect(socket.sent[0], {'kind': 'pair', 'code': '123-456'});
      expect(socket.sent[1]['kind'], 'hello');
      expect(
        socket.sent[1]['token_proof'],
        aiSkydiveTokenProof('tok', 'nonce-1'),
      );
      expect(await session.screenshot(), [1, 2, 3]);
      final (ok, problem, code) = await session.action({'type': 'click'});
      expect(ok, isTrue);
      expect(problem, isNull);
      expect(code, isNull);
      await session.stop();
      expect(socket.sent.last['kind'], 'stop');
      expect(socket.closed, isTrue);
    });

    test('wrong pairing code fails in plain language', () async {
      final socket = FakeSocket(
        (_) => {'kind': 'error', 'error': 'pairing_failed: wrong code'},
      );
      await expectLater(
        AiSkydiveRemoteSession.connect(
          address: 'h',
          port: 8765,
          pairCode: '000-000',
          socketFactory: (_) async => socket,
        ),
        throwsA(
          isA<AiSkydiveRemoteException>().having(
            (e) => e.message,
            'message',
            contains('配对码不对'),
          ),
        ),
      );
    });

    test('no token and no code refuses before hello', () async {
      final socket = FakeSocket((_) => readyReply());
      await expectLater(
        AiSkydiveRemoteSession.connect(
          address: 'h',
          port: 8765,
          socketFactory: (_) async => socket,
        ),
        throwsA(
          isA<AiSkydiveRemoteException>().having(
            (e) => e.message,
            'message',
            contains('还没配对'),
          ),
        ),
      );
      expect(socket.sent, isEmpty);
    });

    test(
      'confirm_required code surfaces for per-item confirm resend',
      () async {
        var attempts = 0;
        final socket = FakeSocket((message) {
          if (message['kind'] == 'hello') return readyReply();
          attempts++;
          final action = (message['action'] as Map).cast<String, Object?>();
          if (action['confirmed'] != true) {
            return {
              'kind': 'action_result',
              'ok': false,
              'error': 'needs confirmation',
              'code': 'confirm_required',
            };
          }
          return {'kind': 'action_result', 'ok': true, 'error': null};
        });
        final session = await AiSkydiveRemoteSession.connect(
          address: 'h',
          port: 8765,
          token: 'tok',
          socketFactory: (_) async => socket,
        );
        final first = await session.action({'type': 'click'});
        expect(first.$1, isFalse);
        expect(first.$3, 'confirm_required');
        final second = await session.action({
          'type': 'click',
          'confirmed': true,
        });
        expect(second.$1, isTrue);
        expect(attempts, 2);
        await session.close();
      },
    );

    test('disconnect mid-request stops with plain error', () async {
      late FakeSocket socket;
      socket = FakeSocket((message) {
        if (message['kind'] == 'hello') return readyReply();
        scheduleMicrotask(socket.drop);
        return null;
      });
      final session = await AiSkydiveRemoteSession.connect(
        address: 'h',
        port: 8765,
        token: 'tok',
        socketFactory: (_) async => socket,
      );
      var disconnected = false;
      session.onDisconnected = () => disconnected = true;
      await expectLater(
        session.screenshot(),
        throwsA(
          isA<AiSkydiveRemoteException>().having(
            (e) => e.message,
            'message',
            contains('断开'),
          ),
        ),
      );
      expect(disconnected, isTrue);
      expect(session.isClosed, isTrue);
    });
  });
}
