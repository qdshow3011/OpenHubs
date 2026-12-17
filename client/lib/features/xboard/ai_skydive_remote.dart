import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'models.dart';

/// Skydive 远程代理通道（SKYDIVE_PROTOCOL.md）：WebSocket JSON 消息，
/// 配对码换长期令牌，之后 hello 用 HMAC 挑战应答。截图只供当步
/// 规划、不落盘；断连即停，绝不回退控制本机。

String aiSkydiveTokenProof(String token, String nonce) {
  final mac = Hmac(sha256, utf8.encode(token));
  return mac.convert(utf8.encode(nonce)).toString();
}

String aiSkydiveEncodeRemoteMessage(
  String kind, [
  Map<String, Object?> fields = const {},
]) => jsonEncode({'kind': kind, ...fields});

Map<String, Object?>? aiSkydiveDecodeRemoteMessage(Object? raw) {
  if (raw is! String) return null;
  try {
    return xboardAsMap(jsonDecode(raw));
  } catch (_) {
    return null;
  }
}

/// 代理错误码翻成人话；未知错误保留原文便于排查。
String aiSkydiveRemoteErrorText(String raw) {
  final text = raw.trim();
  if (text.startsWith('pairing_failed')) {
    return '配对码不对或已过期：请看对方电脑上代理窗口显示的最新配对码'
        '（10 分钟有效、连错 5 次作废换新码），重新输入。';
  }
  if (text.startsWith('not_paired')) {
    return '对方代理还没配对：请在对方电脑启动代理，'
        '把窗口显示的配对码填到「编辑电脑」里完成配对。';
  }
  if (text.startsWith('unauthorized')) {
    return '配对令牌已失效（对方可能重置过配对）：请在「编辑电脑」里'
        '填对方代理显示的新配对码重新配对。';
  }
  if (text.startsWith('busy')) {
    return '对方电脑正被另一个客户端控制，请等对方结束或停止后再试。';
  }
  if (text.startsWith('dry_run')) {
    return '对方代理处于演练模式（--dry-run），不截图也不执行；'
        '请在对方电脑去掉 --dry-run 重启代理。';
  }
  if (text.contains('confirm_required')) {
    return '该动作需要你逐项确认后才能在对方电脑执行。';
  }
  if (text.contains('forbidden')) {
    return '该动作在禁止清单内，对方代理已拒绝。';
  }
  if (text.startsWith('stopped')) {
    return '远程会话已停止。';
  }
  return text.isEmpty ? '对方代理返回了未知错误。' : '对方代理报错：$text';
}

class AiSkydiveRemoteException implements Exception {
  const AiSkydiveRemoteException(this.message, {this.token});

  final String message;

  /// 配对已成功但 hello 失败（如对方被占线）时带回新令牌，
  /// 上层须保存，否则代理侧令牌已轮换、旧令牌失效。
  final String? token;

  @override
  String toString() => message;
}

class AiSkydiveRemoteReady {
  const AiSkydiveRemoteReady({
    required this.name,
    required this.platform,
    required this.width,
    required this.height,
    required this.screenOk,
    required this.controlOk,
    required this.dryRun,
  });

  final String name;
  final String platform;
  final int width;
  final int height;
  final bool screenOk;
  final bool controlOk;
  final bool dryRun;

  static AiSkydiveRemoteReady fromMessage(Map<String, Object?> message) {
    final screen = xboardAsMap(message['screen']) ?? const {};
    final permissions = xboardAsMap(message['permissions']) ?? const {};
    return AiSkydiveRemoteReady(
      name: xboardAsString(message['name']),
      platform: xboardAsString(message['platform']),
      width: xboardAsInt(screen['width']),
      height: xboardAsInt(screen['height']),
      screenOk: permissions['screen'] == true,
      controlOk: permissions['control'] == true,
      dryRun: message['dry_run'] == true,
    );
  }

  String? get permissionProblem {
    if (!screenOk) {
      return '对方电脑未授予代理屏幕录制权限：请在对方电脑的系统设置里'
          '允许运行代理的终端/Python 录屏，授权后重启代理。';
    }
    if (!controlOk) {
      return '对方电脑未授予代理控制权限：macOS 请在系统设置 > 隐私与安全性 > '
          '辅助功能里允许运行代理的终端/Python，授权后重启代理；'
          'Linux 需安装 xdotool。';
    }
    return null;
  }
}

/// 可注入的传输层：真机走 dart:io WebSocket，测试用假 socket。
abstract class AiSkydiveRemoteSocket {
  Stream<String> get messages;
  void send(String text);
  Future<void> close();
}

typedef AiSkydiveSocketFactory =
    Future<AiSkydiveRemoteSocket> Function(Uri uri);

class _IoSkydiveSocket implements AiSkydiveRemoteSocket {
  _IoSkydiveSocket(this._socket);

  final WebSocket _socket;

  @override
  Stream<String> get messages =>
      _socket.map((event) => event is String ? event : '');

  @override
  void send(String text) => _socket.add(text);

  @override
  Future<void> close() => _socket.close();
}

Future<AiSkydiveRemoteSocket> aiSkydiveConnectSocket(Uri uri) async =>
    _IoSkydiveSocket(
      await WebSocket.connect(
        uri.toString(),
      ).timeout(const Duration(seconds: 8)),
    );

Uri aiSkydiveAgentUri(String address, int port) =>
    Uri(scheme: 'ws', host: address, port: port, path: '/skydive');

/// 已鉴权的远程会话：请求严格串行，一问一答；断连后所有等待
/// 中的请求以人话错误结束，上层据此停任务。全程只订阅一次
/// socket 流（dart:io WebSocket 是单订阅流）。
class AiSkydiveRemoteSession {
  AiSkydiveRemoteSession._(this._socket) {
    _queue = StreamQueueShim(
      _socket.messages
          .map(aiSkydiveDecodeRemoteMessage)
          .where((message) => message != null)
          .cast<Map<String, Object?>>(),
      onClosed: () {
        if (!_closed) {
          _closed = true;
          onDisconnected?.call();
        }
      },
    );
  }

  final AiSkydiveRemoteSocket _socket;
  late final StreamQueueShim<Map<String, Object?>> _queue;
  late final AiSkydiveRemoteReady ready;

  /// 本次配对新拿到的令牌（用旧令牌连接时为 null）。
  String? token;
  var _closed = false;
  void Function()? onDisconnected;

  bool get isClosed => _closed;

  static Future<AiSkydiveRemoteSession> connect({
    required String address,
    required int port,
    String? token,
    String? pairCode,
    AiSkydiveSocketFactory socketFactory = aiSkydiveConnectSocket,
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final AiSkydiveRemoteSocket socket;
    try {
      socket = await socketFactory(aiSkydiveAgentUri(address, port));
    } on TimeoutException {
      throw AiSkydiveRemoteException(
        '连接 $address:$port 超时：请确认两台电脑网络互通、'
        '对方代理已启动且 $port 端口已放行。',
      );
    } on SocketException catch (error) {
      throw AiSkydiveRemoteException(
        aiSkydiveSocketErrorText(error, address, port),
      );
    } catch (error) {
      if (error is AiSkydiveRemoteException) rethrow;
      throw AiSkydiveRemoteException('连不上对方代理：$error');
    }
    final session = AiSkydiveRemoteSession._(socket);
    try {
      final challenge = await session._next('等待挑战', timeout);
      if (challenge['kind'] != 'challenge') {
        throw const AiSkydiveRemoteException('对方端口上的服务不是 Skydive 代理，请核对地址与端口。');
      }
      final nonce = xboardAsString(challenge['nonce']);
      var effectiveToken = token?.trim() ?? '';
      final code = pairCode?.trim() ?? '';
      if (code.isNotEmpty) {
        socket.send(aiSkydiveEncodeRemoteMessage('pair', {'code': code}));
        final paired = await session._next('等待配对结果', timeout);
        if (paired['kind'] != 'paired') {
          throw AiSkydiveRemoteException(
            aiSkydiveRemoteErrorText(xboardAsString(paired['error'])),
          );
        }
        effectiveToken = xboardAsString(paired['token']);
        if (effectiveToken.isEmpty) {
          throw const AiSkydiveRemoteException('配对成功但代理没返回令牌，请重试。');
        }
        session.token = effectiveToken;
      }
      if (effectiveToken.isEmpty) {
        throw const AiSkydiveRemoteException(
          '这台电脑还没配对：请点「编辑」，填对方代理窗口显示的配对码完成配对。',
        );
      }
      socket.send(
        aiSkydiveEncodeRemoteMessage('hello', {
          'token_proof': aiSkydiveTokenProof(effectiveToken, nonce),
        }),
      );
      final readyMessage = await session._next('等待代理就绪', timeout);
      if (readyMessage['kind'] != 'ready') {
        throw AiSkydiveRemoteException(
          aiSkydiveRemoteErrorText(xboardAsString(readyMessage['error'])),
        );
      }
      session.ready = AiSkydiveRemoteReady.fromMessage(readyMessage);
      return session;
    } on AiSkydiveRemoteException catch (error) {
      await session.close();
      if (session.token != null && error.token == null) {
        throw AiSkydiveRemoteException(error.message, token: session.token);
      }
      rethrow;
    } catch (_) {
      await session.close();
      rethrow;
    }
  }

  Future<Map<String, Object?>> _next(String what, Duration timeout) async {
    try {
      return await _queue.next.timeout(timeout);
    } on TimeoutException {
      throw AiSkydiveRemoteException('对方代理没有回应（$what），请确认代理版本与网络后重试。');
    } on StateError {
      throw const AiSkydiveRemoteException('与对方代理的连接已断开，任务已停止。');
    }
  }

  Future<Map<String, Object?>> _request(
    String kind, [
    Map<String, Object?> fields = const {},
    Duration timeout = const Duration(seconds: 30),
  ]) async {
    if (_closed) {
      throw const AiSkydiveRemoteException('远程会话已断开，任务已停止。');
    }
    _socket.send(aiSkydiveEncodeRemoteMessage(kind, fields));
    try {
      return await _next('等待$kind回应', timeout);
    } on AiSkydiveRemoteException catch (error) {
      if (error.message.contains('没有回应')) {
        throw const AiSkydiveRemoteException('对方代理长时间没回应，任务已停止。');
      }
      rethrow;
    }
  }

  Future<List<int>> screenshot() async {
    final reply = await _request('screenshot');
    if (reply['kind'] != 'screenshot') {
      throw AiSkydiveRemoteException(
        aiSkydiveRemoteErrorText(xboardAsString(reply['error'])),
      );
    }
    try {
      final bytes = base64Decode(xboardAsString(reply['png_base64']));
      if (bytes.isEmpty) throw const FormatException('empty');
      return bytes;
    } catch (_) {
      throw const AiSkydiveRemoteException('对方代理返回的截图损坏，请重试。');
    }
  }

  /// 返回 (ok, errorText, code)；code 供上层识别 confirm_required
  /// 后逐项确认再重发。
  Future<(bool, String?, String?)> action(Map<String, Object?> action) async {
    final reply = await _request('action', {
      'action': action,
    }, const Duration(seconds: 60));
    if (reply['kind'] != 'action_result') {
      return (
        false,
        aiSkydiveRemoteErrorText(xboardAsString(reply['error'])),
        null,
      );
    }
    if (reply['ok'] == true) return (true, null, null);
    final code = xboardAsString(reply['code']);
    return (
      false,
      aiSkydiveRemoteErrorText(xboardAsString(reply['error'])),
      code.isEmpty ? null : code,
    );
  }

  Future<void> stop() async {
    if (_closed) return;
    try {
      await _request('stop', const {}, const Duration(seconds: 3));
    } catch (_) {}
    await close();
  }

  Future<void> close() async {
    if (_closed) {
      await _queue.cancel();
      return;
    }
    _closed = true;
    await _queue.cancel();
    await _socket.close().catchError((_) {});
  }
}

/// Stream 的逐条取用小垫片（避免引入 stream_transform 依赖）。
class StreamQueueShim<T> {
  StreamQueueShim(Stream<T> stream, {void Function()? onClosed}) {
    _onClosed = onClosed;
    _subscription = stream.listen(
      (event) {
        final waiter = _waiter;
        if (waiter != null && !waiter.isCompleted) {
          _waiter = null;
          waiter.complete(event);
        } else {
          _buffer.add(event);
        }
      },
      onError: (Object error) => _fail(error),
      onDone: () => _fail(StateError('closed')),
    );
  }

  final _buffer = <T>[];
  Completer<T>? _waiter;
  Object? _failure;
  late final StreamSubscription<T> _subscription;
  void Function()? _onClosed;

  void _fail(Object error) {
    _failure ??= error;
    _onClosed?.call();
    final waiter = _waiter;
    if (waiter != null && !waiter.isCompleted) {
      _waiter = null;
      waiter.completeError(error);
    }
  }

  Future<T> get next {
    if (_buffer.isNotEmpty) return Future.value(_buffer.removeAt(0));
    final failure = _failure;
    if (failure != null) return Future.error(failure);
    final waiter = Completer<T>();
    _waiter = waiter;
    return waiter.future;
  }

  Future<void> cancel() => _subscription.cancel();
}

String aiSkydiveSocketErrorText(
  SocketException error,
  String address,
  int port,
) {
  return switch (error.osError?.errorCode) {
    61 || 111 =>
      '连接被拒绝：对方电脑没在 $port 端口运行 Skydive 代理，'
          '或防火墙拦住了。请在对方电脑启动代理后重试。',
    110 || 60 => '连接超时：多半不在同一网络、地址填错，或对方防火墙未放行 $port 端口。',
    _ =>
      '连不上 $address:$port：请核对地址，确认两台电脑网络互通、'
          '对方代理已启动且端口已放行。（${error.message}）',
  };
}

/// GET /health 身份确认（不含令牌/配对码），供「测试」按钮用。
Future<Map<String, Object?>> aiSkydiveFetchHealth(
  String address,
  int port,
) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
  try {
    final request = await client
        .getUrl(Uri(scheme: 'http', host: address, port: port, path: '/health'))
        .timeout(const Duration(seconds: 5));
    final response = await request.close().timeout(const Duration(seconds: 5));
    final body = await response.transform(utf8.decoder).join();
    final decoded = aiSkydiveDecodeRemoteMessage(body);
    if (response.statusCode != 200 || decoded == null) {
      throw const AiSkydiveRemoteException('对方端口有服务，但不是 Skydive 代理，请核对地址与端口。');
    }
    return decoded;
  } on SocketException catch (error) {
    throw AiSkydiveRemoteException(
      aiSkydiveSocketErrorText(error, address, port),
    );
  } on TimeoutException {
    throw AiSkydiveRemoteException('连接超时：请确认两台电脑网络互通、对方代理已启动且 $port 端口已放行。');
  } finally {
    client.close(force: true);
  }
}

String aiSkydiveHealthLabel(
  Map<String, Object?> health, {
  required bool hasToken,
}) {
  if (health['service'] != 'skydive-agent' || health['ok'] != true) {
    return '对方端口有服务，但不是 Skydive 代理，请核对地址与端口。';
  }
  final name = xboardAsString(health['name']);
  final platform = xboardAsString(health['platform']);
  final paired = health['paired'] == true;
  final dryRun = health['dry_run'] == true;
  final base = '代理在线：$name（$platform）';
  if (dryRun) return '$base，处于演练模式（--dry-run），不能截图执行。';
  if (!paired) return '$base，尚未配对：点「编辑」填配对码完成配对。';
  if (!hasToken) {
    return '$base，已与别的客户端配对：点「编辑」填新配对码重新配对'
        '（对方代理需 --reset-pairing 发新码）。';
  }
  return '$base，已配对，可远程执行。';
}

/// 下发给代理的动作白名单：真实 type、0–1000 坐标、高风险确认
/// 标记；绝不转发任何免确认字段。
Map<String, Object?> aiSkydiveRemoteActionPayload(
  Map<String, Object?> action, {
  required String effectiveType,
  required bool confirmed,
  required bool dryRun,
}) {
  return {
    'type': effectiveType,
    'coordinate_space': 'normalized_0_1000',
    if (action['x'] != null) 'x': action['x'],
    if (action['y'] != null) 'y': action['y'],
    if (xboardAsString(action['text'] ?? action['input']).isNotEmpty)
      'text': xboardAsString(action['text'] ?? action['input']),
    if (xboardAsString(action['key'] ?? action['keys']).isNotEmpty)
      'key': xboardAsString(action['key'] ?? action['keys']),
    if (xboardAsString(action['app'] ?? action['application']).isNotEmpty)
      'app': xboardAsString(action['app'] ?? action['application']),
    if (action['seconds'] != null) 'seconds': action['seconds'],
    if (action['amount'] != null) 'amount': action['amount'],
    if (action['delta_y'] != null) 'delta_y': action['delta_y'],
    if (confirmed) 'confirmed': true,
    if (dryRun) 'dry_run': true,
  };
}
