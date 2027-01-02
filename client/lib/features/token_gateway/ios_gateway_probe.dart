import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import 'token_gateway_models.dart';

/// App side of the iOS local-gateway memory verification (item 6).
///
/// The gateway itself runs in the PacketTunnel extension
/// (ios/PacketTunnel/TokenGateway.swift) on 127.0.0.1:3011 while the
/// tunnel process is alive. This class only writes its config into
/// the app group, reads the probe status back over the service
/// channel, and runs a streaming self-check against the loopback
/// listener. Until the device verdict passes, software keeps using
/// the cloud address; this probe never flips that on its own.
class IosGatewayProbe {
  static const _service = MethodChannel('io.shtong.app/service');
  static const configFileName = 'token-gateway.json';
  static const probeLogFileName = 'gateway-probe.jsonl';

  static Map<String, Object?> configJson({
    required bool enabled,
    required String cloudKey,
    required String? selectedModelId,
    required bool forceSelected,
    required Map<String, String> localKeys,
    required List<GatewayModel> catalog,
  }) => {
    'enabled': enabled,
    'cloud_key': cloudKey,
    'selected_model': selectedModelId ?? '',
    'force_selected': forceSelected,
    'local_keys': localKeys,
    'known_models': [for (final model in catalog) model.id],
    'catalog': [
      for (final model in catalog)
        {'id': model.id, 'vendor': model.vendor},
    ],
    'cloud_base_url': tokenGatewayCloudBaseUrl,
  };

  static Future<String?> _homePath() async {
    try {
      return await _service.invokeMethod<String>('appGroupPath');
    } catch (_) {
      return null;
    }
  }

  /// Writes the config the extension picks up (it also polls the
  /// file mtime every 5s, so this works before the tunnel starts).
  static Future<bool> writeConfig(Map<String, Object?> config) async {
    final home = await _homePath();
    if (home == null || home.isEmpty) return false;
    try {
      await File(
        '$home/$configFileName',
      ).writeAsString(jsonEncode(config), flush: true);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Probe status from the extension, or null when the tunnel (and
  /// therefore the gateway) is not running.
  static Future<Map<String, Object?>?> status({
    bool reload = false,
    bool resetStats = false,
  }) async {
    final type = resetStats
        ? 'gatewayResetStats'
        : reload
        ? 'gatewayReload'
        : 'gatewayStatus';
    try {
      final text = await _service.invokeMethod<String>(
        'gatewayMessage',
        type,
      );
      if (text == null || text.isEmpty) return null;
      final decoded = jsonDecode(text);
      return decoded is Map ? Map<String, Object?>.from(decoded) : null;
    } catch (_) {
      return null;
    }
  }

  /// Tail of the JSONL evidence log the extension appends in the app
  /// group; survives an extension kill, unlike the live status.
  static Future<List<Map<String, Object?>>> probeLogTail({
    int maxLines = 200,
  }) async {
    final home = await _homePath();
    if (home == null || home.isEmpty) return const [];
    try {
      final lines = await File(
        '$home/$probeLogFileName',
      ).readAsLines();
      final tail = lines.length > maxLines
          ? lines.sublist(lines.length - maxLines)
          : lines;
      final entries = <Map<String, Object?>>[];
      for (final line in tail) {
        if (line.trim().isEmpty) continue;
        try {
          final decoded = jsonDecode(line);
          if (decoded is Map) {
            entries.add(Map<String, Object?>.from(decoded));
          }
        } catch (_) {}
      }
      return entries;
    } catch (_) {
      return const [];
    }
  }

  /// One streaming chat call through the loopback gateway; reports
  /// time to first byte and chunk count so a device run can tell a
  /// real stream from a buffered reply.
  static Future<IosGatewayStreamCheck> verifyStream(String localKey) async {
    final stopwatch = Stopwatch()..start();
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      final request = await client.postUrl(
        Uri.parse('$tokenGatewayLocalBaseUrl/chat/completions'),
      );
      request.headers.contentType = ContentType.json;
      request.headers.set('authorization', 'Bearer $localKey');
      request.write(
        jsonEncode({
          'model': tokenGatewayVirtualModel,
          'messages': [
            {'role': 'user', 'content': 'ping'},
          ],
          'max_tokens': 16,
          'stream': true,
        }),
      );
      final response = await request.close().timeout(
        const Duration(seconds: 60),
      );
      var firstByteMs = -1;
      var chunks = 0;
      var bytes = 0;
      var sawDone = false;
      await for (final chunk in response.timeout(
        const Duration(seconds: 120),
      )) {
        if (firstByteMs < 0) {
          firstByteMs = stopwatch.elapsedMilliseconds;
        }
        chunks++;
        bytes += chunk.length;
        if (utf8.decode(chunk, allowMalformed: true).contains('[DONE]')) {
          sawDone = true;
        }
      }
      final ok =
          response.statusCode >= 200 &&
          response.statusCode < 300 &&
          chunks > 0;
      return IosGatewayStreamCheck(
        ok: ok,
        statusCode: response.statusCode,
        firstByteMs: firstByteMs,
        chunks: chunks,
        bytes: bytes,
        sawDone: sawDone,
        durationMs: stopwatch.elapsedMilliseconds,
        message: ok
            ? 'iOS 本地网关流式验证成功（首字节 ${firstByteMs}ms，'
                  '$chunks 块）'
            : 'iOS 本地网关验证失败 HTTP ${response.statusCode}',
      );
    } catch (error) {
      return IosGatewayStreamCheck(
        ok: false,
        statusCode: 0,
        firstByteMs: -1,
        chunks: 0,
        bytes: 0,
        sawDone: false,
        durationMs: stopwatch.elapsedMilliseconds,
        message: 'iOS 本地网关未响应（需先开联网/VPN 使扩展运行）：$error',
      );
    } finally {
      client.close(force: true);
    }
  }
}

class IosGatewayStreamCheck {
  const IosGatewayStreamCheck({
    required this.ok,
    required this.statusCode,
    required this.firstByteMs,
    required this.chunks,
    required this.bytes,
    required this.sawDone,
    required this.durationMs,
    required this.message,
  });

  final bool ok;
  final int statusCode;
  final int firstByteMs;
  final int chunks;
  final int bytes;
  final bool sawDone;
  final int durationMs;
  final String message;
}

/// Pass/fail gate for the device run (GATEWAY_PROBE.md). Pure so the
/// thresholds are unit-tested; the numbers fed in must come from a
/// real device, never from this code.
({bool pass, List<String> reasons}) iosGatewayVerdict({
  required double peakFootprintMb,
  required double minAvailableMb,
  required int uptimeSec,
  required int streamOk,
  required int streamFail,
  required int extensionRestarts,
  required bool vpnStayedConnected,
}) {
  final reasons = <String>[];
  if (peakFootprintMb > 45) {
    reasons.add('扩展内存峰值 ${peakFootprintMb}MB 超过 45MB 门槛（上限约 50MB）');
  }
  if (minAvailableMb >= 0 && minAvailableMb < 5) {
    reasons.add('可用内存最低 ${minAvailableMb}MB，距 jetsam 不足 5MB');
  }
  if (uptimeSec < 2 * 60 * 60) {
    reasons.add('长后台存活 ${(uptimeSec / 3600).toStringAsFixed(1)}h 不足 2h');
  }
  final streams = streamOk + streamFail;
  if (streams < 20) {
    reasons.add('流式调用样本 $streams 次不足 20 次');
  } else if (streamOk / streams < 0.95) {
    reasons.add('流式成功率 ${(streamOk / streams * 100).round()}% 低于 95%');
  }
  if (extensionRestarts > 0) {
    reasons.add('扩展重启 $extensionRestarts 次（疑 jetsam 杀进程）');
  }
  if (!vpnStayedConnected) {
    reasons.add('验证期间 VPN 断线，网关与 VPN 未共存');
  }
  return (pass: reasons.isEmpty, reasons: reasons);
}
