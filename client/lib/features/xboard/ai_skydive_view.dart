import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:shtong/common/common.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'ai_internal_app_framework.dart';
import 'ai_internal_apps.dart';
import 'ai_skydive_remote.dart';
import 'models.dart';

bool get aiSkydiveIsDesktop =>
    Platform.isMacOS || Platform.isWindows || Platform.isLinux;

const aiSkydiveLocalTargetId = 'local';
const aiSkydiveDefaultAgentPort = 8765;

/// One computer Skydive may control. The local machine is implicit
/// and always present; remote rows are user-configured addresses of
/// a Skydive desktop agent on that computer.
class AiSkydiveTarget {
  const AiSkydiveTarget({
    required this.id,
    required this.name,
    this.address = '',
    this.port = aiSkydiveDefaultAgentPort,
  });

  final String id;
  final String name;
  final String address;
  final int port;

  bool get isLocal => id == aiSkydiveLocalTargetId;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'address': address,
    'port': port,
  };

  static AiSkydiveTarget? fromJson(Object? value) {
    final map = xboardAsMap(value);
    if (map == null) return null;
    final id = xboardAsString(map['id']).trim();
    final name = xboardAsString(map['name']).trim();
    final address = xboardAsString(map['address']).trim();
    final port = xboardAsInt(map['port']);
    if (id.isEmpty || id == aiSkydiveLocalTargetId) return null;
    if (name.isEmpty || address.isEmpty) return null;
    if (port < 1 || port > 65535) return null;
    return AiSkydiveTarget(id: id, name: name, address: address, port: port);
  }
}

List<AiSkydiveTarget> aiSkydiveDecodeTargets(Object? stored) {
  if (stored is! String || stored.trim().isEmpty) return const [];
  try {
    final decoded = jsonDecode(stored);
    if (decoded is! List) return const [];
    return [for (final item in decoded) ?AiSkydiveTarget.fromJson(item)];
  } catch (_) {
    return const [];
  }
}

/// 配对令牌与目标列表分开存（既有本地偏好存储），删除电脑时
/// 一并删除令牌；令牌不进目标 JSON、不进历史。
Map<String, String> aiSkydiveDecodeTokens(Object? stored) {
  if (stored is! String || stored.trim().isEmpty) return const {};
  try {
    final map = xboardAsMap(jsonDecode(stored));
    if (map == null) return const {};
    return {
      for (final entry in map.entries)
        if (xboardAsString(entry.value).isNotEmpty)
          entry.key: xboardAsString(entry.value),
    };
  } catch (_) {
    return const {};
  }
}

String? aiSkydiveValidateTarget({
  required String name,
  required String address,
  required String portText,
}) {
  if (name.trim().isEmpty) return '请给这台电脑起个名字，如「办公室台式机」。';
  final host = address.trim();
  if (host.isEmpty) return '请填写对方电脑的 IP 地址或主机名。';
  if (host.contains(' ') || host.contains('/') || host.contains(':')) {
    return '地址只填 IP 或主机名，不要带协议、路径或端口，如 192.168.1.20。';
  }
  final port = int.tryParse(portText.trim());
  if (port == null || port < 1 || port > 65535) {
    return '端口须是 1–65535 的数字，Skydive 代理默认 $aiSkydiveDefaultAgentPort。';
  }
  return null;
}

/// Server plans carry coordinates normalized to 0–1000; the local
/// drivers need real pixels/points in the screen's own space.
int aiSkydivePixel(int normalized, int extent) {
  if (extent <= 0) return normalized;
  final clamped = normalized.clamp(0, 1000);
  return (clamped * extent / 1000).round().clamp(0, extent - 1);
}

/// The server rewrites high-risk plans to confirm_needed and drops
/// the original type; recover it from the fields that survive.
String aiSkydiveEffectiveType(Map<String, Object?> action) {
  final type = xboardAsString(action['type'] ?? action['action']).trim();
  if (type != 'confirm_needed') return type;
  if (xboardAsString(action['app'] ?? action['application']).isNotEmpty) {
    return 'open_app';
  }
  if (action['x'] != null && action['y'] != null) return 'click';
  if (xboardAsString(action['text'] ?? action['input']).isNotEmpty) {
    return 'type';
  }
  return type;
}

/// 首页历史（方案一第9项）里的一条 Skydive 任务记录：整项
/// 任务汇总一条（目标、指令、每步规划/执行、收尾状态），
/// 不是每步规划各一条。无实际步骤时返回空、不入历史。
String aiSkydiveHistoryText({
  required String targetName,
  required String instruction,
  required List<String> steps,
  required bool stopped,
}) {
  final body = [
    for (final step in steps)
      if (step.trim().isNotEmpty &&
          !step.startsWith('目标电脑：') &&
          !step.startsWith('指令：'))
        step.trim(),
  ];
  if (body.isEmpty) return '';
  return ['目标电脑：$targetName', ...body, if (stopped) '任务已停止。'].join('\n');
}

/// Skydive（桌面端专属）: pick a target computer first, then
/// screenshot -> server plan -> local fixed actions, with the local
/// safety gate in front of every step. Interaction follows the
/// desktop-agent pattern: explicit target, permission checks up
/// front, live status, stop anytime, sensitive actions pause for a
/// confirmation that cannot be disabled.
class AiSkydiveAppPage extends AiInternalPage {
  const AiSkydiveAppPage({
    super.key,
    required super.app,
    required super.overview,
    required super.onClose,
    super.trialLocked,
    super.balanceCents,
    super.onBackToAi,
    super.onTabSelected,
  });

  @override
  AiInternalPageState<AiSkydiveAppPage> createState() => _AiSkydiveState();
}

class _AiSkydiveState extends AiInternalPageState<AiSkydiveAppPage> {
  final _input = TextEditingController();
  final _speech = SpeechToText();
  var _dryRun = false;
  var _running = false;
  var _stopped = false;
  var _listening = false;
  var _stateLabel = '待命';
  var _steps = const <String>[];
  var _targets = const <AiSkydiveTarget>[];
  var _selectedId = aiSkydiveLocalTargetId;
  var _checking = false;
  bool? _screenshotOk;
  bool? _controlOk;
  String? _checkNote;
  final _remoteStatus = <String, String>{};
  var _tokens = const <String, String>{};
  AiSkydiveRemoteSession? _remoteSession;
  (int, int)? _screenExtent;
  var _taskCostCents = 0;
  Process? _currentProcess;

  AiSkydiveTarget get _localTarget => AiSkydiveTarget(
    id: aiSkydiveLocalTargetId,
    name: '本机（${Platform.localHostname}）',
  );

  AiSkydiveTarget get _selected {
    for (final target in _targets) {
      if (target.id == _selectedId) return target;
    }
    return _localTarget;
  }

  bool get _localReady => _screenshotOk == true && _controlOk == true;

  @override
  void initState() {
    super.initState();
    if (aiSkydiveIsDesktop) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_probeLocal());
      });
    }
  }

  @override
  void onPrefsLoaded(Map<String, Object?> prefs) {
    if (!mounted) return;
    final targets = aiSkydiveDecodeTargets(prefs['aiSkydiveTargets']);
    _tokens = aiSkydiveDecodeTokens(prefs['aiSkydiveTokens']);
    final selected = xboardAsString(prefs['aiSkydiveSelectedTarget']);
    setState(() {
      _targets = targets;
      _selectedId = targets.any((target) => target.id == selected)
          ? selected
          : aiSkydiveLocalTargetId;
      _dryRun = prefs['aiSkydiveDryRun'] == true;
    });
  }

  @override
  void dispose() {
    _stopped = true;
    _currentProcess?.kill();
    unawaited(_remoteSession?.close() ?? Future<void>.value());
    _input.dispose();
    unawaited(_speech.stop());
    super.dispose();
  }

  void _log(String line) {
    if (mounted) setState(() => _steps = [..._steps, line]);
  }

  Future<void> _persistTargets() async {
    await savePref(
      'aiSkydiveTargets',
      jsonEncode([for (final target in _targets) target.toJson()]),
    );
    await savePref('aiSkydiveSelectedTarget', _selectedId);
  }

  Future<void> _persistTokens() =>
      savePref('aiSkydiveTokens', jsonEncode(_tokens));

  void _selectTarget(String id) {
    if (_running) return;
    setState(() => _selectedId = id);
    unawaited(_persistTargets());
  }

  Future<void> _probeLocal() async {
    if (_checking || !mounted) return;
    setState(() => _checking = true);
    final shot = await _capturePng();
    bool? control;
    String? note;
    try {
      if (Platform.isMacOS) {
        final result = await Process.run('osascript', [
          '-e',
          'tell application "System Events" to return UI elements enabled',
        ]).timeout(const Duration(seconds: 8));
        control =
            result.exitCode == 0 &&
            result.stdout.toString().trim().toLowerCase() == 'true';
        if (!control) {
          note = '辅助功能未授权：请到系统设置 > 隐私与安全性 > 辅助功能，允许本应用控制电脑。';
        }
      } else if (Platform.isLinux) {
        final result = await Process.run('which', ['xdotool']);
        control = result.exitCode == 0;
        if (!control) note = '本机缺少 xdotool，无法执行点击/输入；请先安装 xdotool。';
      } else if (Platform.isWindows) {
        control = true;
      }
    } catch (_) {
      control = false;
      note = '控制通道检测失败，请确认系统自动化权限后点「重新检测」。';
    }
    if (shot == null) {
      note = Platform.isMacOS
          ? '屏幕录制未授权：请到系统设置 > 隐私与安全性 > 屏幕录制，允许本应用后重启应用再检测。'
          : '截图失败：Linux 需安装 scrot、gnome-screenshot 或 ImageMagick 之一。';
    }
    if (!mounted) return;
    setState(() {
      _checking = false;
      _screenshotOk = shot != null;
      _controlOk = control;
      _checkNote = note;
    });
  }

  Future<void> _probeRemote(AiSkydiveTarget target) async {
    setState(() => _remoteStatus[target.id] = '正在测试连接…');
    String label;
    try {
      final health = await aiSkydiveFetchHealth(target.address, target.port);
      label = aiSkydiveHealthLabel(
        health,
        hasToken: (_tokens[target.id] ?? '').isNotEmpty,
      );
    } on AiSkydiveRemoteException catch (error) {
      label = error.message;
    } catch (error) {
      label = '连接测试失败：$error';
    }
    if (mounted) setState(() => _remoteStatus[target.id] = label);
  }

  Future<void> _editTarget([AiSkydiveTarget? existing]) async {
    final name = TextEditingController(text: existing?.name ?? '');
    final address = TextEditingController(text: existing?.address ?? '');
    final port = TextEditingController(
      text: '${existing?.port ?? aiSkydiveDefaultAgentPort}',
    );
    final pairCode = TextEditingController();
    final alreadyPaired =
        existing != null && (_tokens[existing.id] ?? '').isNotEmpty;
    String? error;
    var pairing = false;
    String? pairedToken;
    final saved = await dialogs.showCommonDialog<bool>(
      child: Builder(
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: existing == null ? '添加电脑' : '编辑电脑',
            actions: [
              TextButton(
                onPressed: pairing
                    ? null
                    : () => Navigator.of(dialogContext).pop(false),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: pairing
                    ? null
                    : () async {
                        final problem = aiSkydiveValidateTarget(
                          name: name.text,
                          address: address.text,
                          portText: port.text,
                        );
                        if (problem != null) {
                          setDialogState(() => error = problem);
                          return;
                        }
                        final code = pairCode.text.trim();
                        if (code.isEmpty) {
                          Navigator.of(dialogContext).pop(true);
                          return;
                        }
                        setDialogState(() {
                          pairing = true;
                          error = null;
                        });
                        try {
                          final session = await AiSkydiveRemoteSession.connect(
                            address: address.text.trim(),
                            port: int.parse(port.text.trim()),
                            pairCode: code,
                          );
                          pairedToken = session.token;
                          await session.stop();
                          if (dialogContext.mounted) {
                            Navigator.of(dialogContext).pop(true);
                          }
                        } on AiSkydiveRemoteException catch (e) {
                          if (e.token != null) pairedToken = e.token;
                          setDialogState(() {
                            pairing = false;
                            error = e.token == null
                                ? e.message
                                : '${e.message}（配对令牌已保存，'
                                      '清空配对码后点保存即可。）';
                          });
                        } catch (e) {
                          setDialogState(() {
                            pairing = false;
                            error = '配对失败：$e';
                          });
                        }
                      },
                child: Text(pairing ? '配对中…' : '保存'),
              ),
            ],
            child: SizedBox(
              width: 460,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    '填写要控制的那台电脑。对方需运行 Skydive 桌面代理；'
                    '填配对码保存即完成配对，之后可远程执行。',
                  ),
                  const SizedBox(height: 12),
                  const Text('名称'),
                  TextField(
                    controller: name,
                    decoration: const InputDecoration(),
                  ),
                  const SizedBox(height: 10),
                  const Text('IP 地址或主机名'),
                  TextField(
                    controller: address,
                    autocorrect: false,
                    decoration: const InputDecoration(),
                  ),
                  const SizedBox(height: 10),
                  const Text('代理端口（默认 $aiSkydiveDefaultAgentPort）'),
                  TextField(
                    controller: port,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    alreadyPaired
                        ? '配对码（已配对，留空保持；填新码重新配对）'
                        : '配对码（对方代理窗口显示，如 123-456）',
                  ),
                  TextField(
                    controller: pairCode,
                    autocorrect: false,
                    decoration: const InputDecoration(),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 10),
                    Text(error!),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (saved != true || !mounted) {
      name.dispose();
      address.dispose();
      port.dispose();
      pairCode.dispose();
      return;
    }
    final target = AiSkydiveTarget(
      id: existing?.id ?? 'remote-${DateTime.now().millisecondsSinceEpoch}',
      name: name.text.trim(),
      address: address.text.trim(),
      port: int.parse(port.text.trim()),
    );
    setState(() {
      _targets = existing == null
          ? [..._targets, target]
          : [
              for (final item in _targets)
                if (item.id == target.id) target else item,
            ];
      _selectedId = target.id;
      _remoteStatus.remove(target.id);
      if (pairedToken != null) {
        _tokens = {..._tokens, target.id: pairedToken!};
        _remoteStatus[target.id] = '已配对，可远程执行。';
      }
    });
    name.dispose();
    address.dispose();
    port.dispose();
    pairCode.dispose();
    await _persistTargets();
    if (pairedToken != null) await _persistTokens();
    unawaited(_probeRemote(target));
  }

  void _deleteTarget(AiSkydiveTarget target) {
    if (_running) return;
    setState(() {
      _targets = [
        for (final item in _targets)
          if (item.id != target.id) item,
      ];
      if (_selectedId == target.id) {
        _selectedId = aiSkydiveLocalTargetId;
      }
      _remoteStatus.remove(target.id);
      _tokens = {..._tokens}..remove(target.id);
    });
    unawaited(_persistTargets());
    unawaited(_persistTokens());
  }

  Future<void> _voice() async {
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    final available = await _speech.initialize(
      onStatus: (status) {
        if ((status == 'done' || status == 'notListening') && mounted) {
          setState(() => _listening = false);
        }
      },
    );
    if (!available) {
      dialogs.showBanner('语音识别不可用，请检查麦克风权限', level: BannerLevel.warning);
      return;
    }
    setState(() => _listening = true);
    await _speech.listen(
      onResult: (result) {
        if (mounted) setState(() => _input.text = result.recognizedWords);
      },
    );
  }

  Future<List<int>?> _capturePng() async {
    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}/openhubs-skydive-${DateTime.now().millisecondsSinceEpoch}.png';
    try {
      if (Platform.isMacOS) {
        final result = await Process.run('screencapture', ['-x', path]);
        if (result.exitCode != 0) return null;
      } else if (Platform.isWindows) {
        final script =
            'Add-Type -AssemblyName System.Windows.Forms;'
            'Add-Type -AssemblyName System.Drawing;'
            '\$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;'
            '\$bmp=New-Object System.Drawing.Bitmap \$b.Width,\$b.Height;'
            '\$g=[System.Drawing.Graphics]::FromImage(\$bmp);'
            '\$g.CopyFromScreen(\$b.Location,[System.Drawing.Point]::Empty,\$b.Size);'
            '\$bmp.Save(\'$path\');';
        final result = await Process.run('powershell', [
          '-NoProfile',
          '-Command',
          script,
        ]);
        if (result.exitCode != 0) return null;
      } else if (Platform.isLinux) {
        var done = false;
        for (final command in const [
          ['scrot', '--overwrite'],
          ['gnome-screenshot', '-f'],
          ['import', '-window', 'root'],
        ]) {
          try {
            final result = await Process.run(command.first, [
              ...command.skip(1),
              path,
            ]);
            if (result.exitCode == 0) {
              done = true;
              break;
            }
          } catch (_) {}
        }
        if (!done) return null;
      } else {
        return null;
      }
      final file = File(path);
      if (!await file.exists()) return null;
      final bytes = await file.readAsBytes();
      await file.delete().catchError((_) => file);
      return bytes.isEmpty ? null : bytes;
    } catch (_) {
      return null;
    }
  }

  Future<(int, int)?> _loadScreenExtent() async {
    if (_screenExtent != null) return _screenExtent;
    try {
      if (Platform.isMacOS) {
        final result = await Process.run('osascript', [
          '-e',
          'tell application "Finder" to get bounds of window of desktop',
        ]);
        final parts = result.stdout
            .toString()
            .split(',')
            .map((part) => int.tryParse(part.trim()))
            .toList();
        if (parts.length == 4 && parts[2] != null && parts[3] != null) {
          _screenExtent = (parts[2]!, parts[3]!);
        }
      } else if (Platform.isWindows) {
        const boundsScript =
            'Add-Type -AssemblyName System.Windows.Forms;'
            '\$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;'
            '"\$(\$b.Width)x\$(\$b.Height)"';
        final result = await Process.run('powershell', [
          '-NoProfile',
          '-Command',
          boundsScript,
        ]);
        final match = RegExp(
          r'(\d+)x(\d+)',
        ).firstMatch(result.stdout.toString());
        if (match != null) {
          _screenExtent = (
            int.parse(match.group(1)!),
            int.parse(match.group(2)!),
          );
        }
      } else if (Platform.isLinux) {
        final result = await Process.run('xdotool', ['getdisplaygeometry']);
        final parts = result.stdout.toString().trim().split(RegExp(r'\s+'));
        if (parts.length == 2) {
          final width = int.tryParse(parts[0]);
          final height = int.tryParse(parts[1]);
          if (width != null && height != null) {
            _screenExtent = (width, height);
          }
        }
      }
    } catch (_) {}
    return _screenExtent;
  }

  Future<bool> _confirmHighRisk(String description) async {
    final confirmed = await dialogs.showCommonDialog<bool>(
      dismissible: false,
      child: Builder(
        builder: (dialogContext) => AlertDialog(
          title: '高风险动作确认',
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消执行'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('确认执行'),
            ),
          ],
          child: SizedBox(
            width: 520,
            child: Text(
              '将要在「${_selected.name}」上执行：$description\n\n'
              '此类动作（付款/删除/发送/输密码/安装/系统设置等）必须逐项确认，'
              '该确认不可关闭、不可设为自动通过。',
            ),
          ),
        ),
      ),
    );
    return confirmed == true;
  }

  String _escapeApple(String value) =>
      value.replaceAll('\\', '\\\\').replaceAll('"', '\\"');

  Future<(bool, String?)> _executeAction(Map<String, Object?> action) async {
    final type = aiSkydiveEffectiveType(action);
    final extent = await _loadScreenExtent();
    final x = aiSkydivePixel(xboardAsInt(action['x']), extent?.$1 ?? 0);
    final y = aiSkydivePixel(xboardAsInt(action['y']), extent?.$2 ?? 0);
    final text = xboardAsString(action['text'] ?? action['input']);
    final key = xboardAsString(action['key'] ?? action['keys']).isNotEmpty
        ? xboardAsString(action['key'] ?? action['keys'])
        : text;
    final appName = xboardAsString(action['app'] ?? action['application']);
    final scrollUp = text.toLowerCase().contains('up') || text.contains('上');
    if (_dryRun) {
      _log('演练模式：$type ${text.isEmpty ? '' : text}（未实际执行）');
      return (true, null);
    }
    if (type == 'wait') {
      await Future<void>.delayed(const Duration(seconds: 2));
      return (true, null);
    }
    try {
      if (Platform.isMacOS) {
        const keyCodes = {
          'enter': 36,
          'return': 36,
          'tab': 48,
          'space': 49,
          'delete': 51,
          'backspace': 51,
          'esc': 53,
          'escape': 53,
          'left': 123,
          'right': 124,
          'down': 125,
          'up': 126,
        };
        final code = keyCodes[key.trim().toLowerCase()];
        final script = switch (type) {
          'click' => 'tell application "System Events" to click at {$x, $y}',
          'double_click' =>
            'tell application "System Events" to double click at {$x, $y}',
          'type' =>
            'tell application "System Events" to keystroke '
                '"${_escapeApple(text)}"',
          'key' =>
            code != null
                ? 'tell application "System Events" to key code $code'
                : 'tell application "System Events" to keystroke '
                      '"${_escapeApple(key)}"',
          'scroll' =>
            'tell application "System Events" to key code '
                '${scrollUp ? 126 : 125}',
          'open_app' =>
            'tell application "${_escapeApple(appName)}" to activate',
          _ => '',
        };
        if (script.isEmpty) return (false, '不支持的动作类型：$type');
        _currentProcess = await Process.start('osascript', ['-e', script]);
      } else if (Platform.isWindows) {
        final escaped = text.replaceAll("'", "''");
        final escapedApp = appName.replaceAll("'", "''");
        const sendKeys = {
          'enter': '{ENTER}',
          'return': '{ENTER}',
          'tab': '{TAB}',
          'esc': '{ESC}',
          'escape': '{ESC}',
          'backspace': '{BS}',
          'delete': '{DEL}',
          'up': '{UP}',
          'down': '{DOWN}',
          'left': '{LEFT}',
          'right': '{RIGHT}',
          'space': ' ',
        };
        final sendKey =
            sendKeys[key.trim().toLowerCase()] ??
            (key.length == 1 ? key : '{$key}');
        final clickScript =
            'Add-Type -AssemblyName System.Windows.Forms;'
            '[System.Windows.Forms.Cursor]::Position='
            'New-Object System.Drawing.Point($x,$y);'
            'Add-Type -MemberDefinition '
            '"[DllImport(\\"user32.dll\\")] public static extern void '
            'mouse_event(int f,int x,int y,int d,int e);" '
            '-Name M -Namespace W;'
            '[W.M]::mouse_event(0x02,0,0,0,0);[W.M]::mouse_event(0x04,0,0,0,0);';
        final script = switch (type) {
          'click' => clickScript,
          'double_click' =>
            '$clickScript'
                '[W.M]::mouse_event(0x02,0,0,0,0);'
                '[W.M]::mouse_event(0x04,0,0,0,0);',
          'type' =>
            'Add-Type -AssemblyName System.Windows.Forms;'
                "[System.Windows.Forms.SendKeys]::SendWait('$escaped')",
          'key' =>
            'Add-Type -AssemblyName System.Windows.Forms;'
                "[System.Windows.Forms.SendKeys]::SendWait('$sendKey')",
          'scroll' =>
            'Add-Type -MemberDefinition '
                '"[DllImport(\\"user32.dll\\")] public static extern void '
                'mouse_event(int f,int x,int y,int d,int e);" '
                '-Name M -Namespace W;'
                '[W.M]::mouse_event(0x0800,0,0,${scrollUp ? 360 : -360},0);',
          'open_app' => "Start-Process '$escapedApp'",
          _ => '',
        };
        if (script.isEmpty) return (false, '不支持的动作类型：$type');
        _currentProcess = await Process.start('powershell', [
          '-NoProfile',
          '-Command',
          script,
        ]);
      } else if (Platform.isLinux) {
        const xdotoolKeys = {
          'enter': 'Return',
          'return': 'Return',
          'esc': 'Escape',
          'escape': 'Escape',
          'backspace': 'BackSpace',
          'delete': 'Delete',
          'up': 'Up',
          'down': 'Down',
          'left': 'Left',
          'right': 'Right',
          'space': 'space',
          'tab': 'Tab',
        };
        final args = switch (type) {
          'click' => ['mousemove', '$x', '$y', 'click', '1'],
          'double_click' => [
            'mousemove',
            '$x',
            '$y',
            'click',
            '--repeat',
            '2',
            '1',
          ],
          'type' => ['type', '--', text],
          'key' => ['key', xdotoolKeys[key.trim().toLowerCase()] ?? key],
          'scroll' => ['click', scrollUp ? '4' : '5'],
          'open_app' => null,
          _ => const <String>[],
        };
        if (type == 'open_app') {
          _currentProcess = await Process.start(appName, const []);
        } else if (args == null || args.isEmpty) {
          return (false, '不支持的动作类型：$type');
        } else {
          _currentProcess = await Process.start('xdotool', args);
        }
      } else {
        return (false, '当前平台不支持桌面控制');
      }
      final process = _currentProcess!;
      final stderrText = process.stderr
          .transform(utf8.decoder)
          .join()
          .catchError((_) => '');
      final exitCode = await process.exitCode;
      _currentProcess = null;
      if (exitCode == 0) return (true, null);
      final detail = (await stderrText).trim();
      return (
        false,
        detail.isEmpty
            ? '系统拒绝了该动作（退出码 $exitCode），多半是辅助功能/自动化权限未授予。'
            : detail.split('\n').first,
      );
    } on ProcessException {
      return (
        false,
        Platform.isLinux
            ? '本机缺少 xdotool，无法执行桌面动作；请安装 xdotool 后重试。'
            : '桌面动作执行工具不可用，请检查系统权限。',
      );
    } catch (error) {
      return (false, '$error');
    }
  }

  /// 远程执行单个动作：高风险已确认带 confirmed:true；代理若
  /// 仍回 confirm_required（其判定更严），逐项确认后重发一次。
  Future<(bool, String?)> _executeRemoteAction(
    AiSkydiveRemoteSession session,
    Map<String, Object?> action,
    String description, {
    required bool confirmed,
  }) async {
    final payload = aiSkydiveRemoteActionPayload(
      action,
      effectiveType: aiSkydiveEffectiveType(action),
      confirmed: confirmed,
      dryRun: _dryRun,
    );
    var (ok, problem, code) = await session.action(payload);
    if (!ok && code == 'confirm_required' && !confirmed && !_dryRun) {
      if (mounted) setState(() => _stateLabel = '等待确认');
      final userConfirmed = await _confirmHighRisk(description);
      if (!userConfirmed) return (false, '用户取消高风险动作，任务停止。');
      (ok, problem, code) = await session.action({
        ...payload,
        'confirmed': true,
      });
    }
    return (ok, problem);
  }

  Future<void> _runTask() async {
    final instruction = _input.text.trim();
    if (instruction.isEmpty || _running) return;
    if (!aiSkydiveIsDesktop) {
      dialogs.showBanner('Skydive 请到电脑端使用', level: BannerLevel.warning);
      return;
    }
    final target = _selected;
    if (aiSkydiveIsForbidden(instruction)) {
      setAppError('该指令属于禁止动作清单，已直接拒绝。');
      return;
    }
    AiSkydiveRemoteSession? session;
    if (target.isLocal) {
      if (!_localReady && !_checking) {
        await _probeLocal();
        if (!_localReady) {
          setAppError('本机还不能被控制：${_checkNote ?? '权限检测未通过'} 处理后点「重新检测」。');
          return;
        }
      }
    } else {
      final token = _tokens[target.id] ?? '';
      if (token.isEmpty) {
        setAppError(
          '「${target.name}」还没配对：请点它的「编辑」，'
          '填对方代理窗口显示的配对码完成配对。为避免误控本机，本次没有执行任何动作。',
        );
        return;
      }
      setState(() {
        _running = true;
        _stopped = false;
        _stateLabel = '正在连接 ${target.name}…';
      });
      try {
        session = await AiSkydiveRemoteSession.connect(
          address: target.address,
          port: target.port,
          token: token,
        );
      } on AiSkydiveRemoteException catch (error) {
        if (mounted) {
          setState(() {
            _running = false;
            _stateLabel = '待命';
            _remoteStatus[target.id] = error.message;
          });
          setAppError(error.message);
        }
        return;
      }
      final permissionProblem = session.ready.permissionProblem;
      if (permissionProblem != null || session.ready.dryRun) {
        final problem =
            permissionProblem ??
            '对方代理处于演练模式（--dry-run），不截图也不执行；'
                '请在对方电脑去掉 --dry-run 重启代理。';
        await session.stop();
        if (mounted) {
          setState(() {
            _running = false;
            _stateLabel = '待命';
            _remoteStatus[target.id] = problem;
          });
          setAppError(problem);
        }
        return;
      }
      _remoteSession = session;
      session.onDisconnected = () {
        if (_running && mounted) {
          setState(() {
            _stopped = true;
            _stateLabel = '已断开';
          });
          _log('与「${target.name}」的连接已断开，任务已停止（不会转而控制本机）。');
        }
      };
      if (mounted) {
        setState(
          () => _remoteStatus[target.id] =
              '已连接：${session!.ready.name}（${session.ready.platform}）',
        );
      }
    }
    final targetPlatform = session?.ready.platform ?? Platform.operatingSystem;
    _taskCostCents = 0;
    setState(() {
      _running = true;
      _stopped = false;
      _stateLabel = '感知中';
      _steps = [
        '目标电脑：${target.name}',
        '指令：$instruction',
        if (_dryRun) '演练模式：只规划不执行',
      ];
    });
    try {
      for (var step = 1; step <= 12; step++) {
        if (_stopped || !mounted) break;
        setState(() => _stateLabel = '感知中（第 $step 步）');
        List<int>? png;
        (int, int)? extent;
        if (session != null) {
          try {
            png = await session.screenshot();
          } on AiSkydiveRemoteException catch (error) {
            _log('远程截图失败：${error.message}');
            break;
          }
          extent = (session.ready.width, session.ready.height);
        } else {
          png = await _capturePng();
          extent = await _loadScreenExtent();
        }
        if (png == null) {
          _log('截图失败：${_checkNote ?? '请确认已授予屏幕录制权限。'}');
          break;
        }
        if (_stopped || !mounted) break;
        setState(() => _stateLabel = '规划中（第 $step 步）');
        final result = await runInternalApp(
          instruction,
          options: {
            'action': 'plan',
            'mode': 'plan',
            'screenshot': 'data:image/png;base64,${base64Encode(png)}',
            'dry_run': _dryRun,
            'step': step,
            'platform': targetPlatform,
            'history': _steps,
            'coordinate_space': 'normalized_0_1000',
            'screen': {'width': extent?.$1, 'height': extent?.$2},
            'target': {
              'id': target.id,
              'name': target.name,
              'local': target.isLocal,
              'platform': targetPlatform,
            },
          },
          runningStatus: '正在感知屏幕并规划下一步…',
        );
        if (result == null || !mounted) break;
        _taskCostCents += result.costCents;
        if (result.text.isNotEmpty) _log(result.text);
        final rawActions = result.extra['actions'];
        final actions = rawActions is List
            ? [for (final item in rawActions) ?xboardAsMap(item)]
            : const <Map<String, Object?>>[];
        if (actions.isEmpty || result.extra['done'] == true) {
          _log('任务完成或无进一步动作。');
          break;
        }
        var failed = false;
        for (final action in actions) {
          if (_stopped || !mounted) break;
          final type = aiSkydiveEffectiveType(action);
          if (type == 'done') break;
          final description = xboardAsString(
            action['description'] ?? action['reason'] ?? type,
          );
          final fullText =
              '$description ${xboardAsString(action['text'])} '
              '${xboardAsString(action['app'])}';
          if (aiSkydiveIsForbidden(fullText)) {
            _log('已拒绝禁止动作（未下发）：$description');
            failed = true;
            break;
          }
          final needsConfirm =
              xboardAsString(action['type']) == 'confirm_needed' ||
              action['confirm'] == true ||
              aiSkydiveIsHighRisk(
                fullText,
                risk: xboardAsString(action['risk']),
              );
          var confirmed = false;
          if (needsConfirm && !_dryRun) {
            setState(() => _stateLabel = '等待确认');
            confirmed = await _confirmHighRisk(
              '$description${xboardAsString(action['text']).isEmpty ? '' : '\n内容：${xboardAsString(action['text'])}'}',
            );
            if (!confirmed) {
              _log('用户取消高风险动作，任务停止。');
              failed = true;
              break;
            }
          }
          if (_stopped || !mounted) break;
          setState(() => _stateLabel = '执行中（第 $step 步）');
          final (bool, String?) outcome;
          try {
            outcome = session != null
                ? await _executeRemoteAction(
                    session,
                    action,
                    description,
                    confirmed: confirmed,
                  )
                : await _executeAction(action);
          } on AiSkydiveRemoteException catch (error) {
            _log('远程执行中断：${error.message}');
            failed = true;
            break;
          }
          final (ok, problem) = outcome;
          _log(
            ok
                ? '已执行：$description'
                : '执行失败：$description${problem == null ? '' : '（$problem）'}',
          );
          if (!ok) {
            failed = true;
            break;
          }
        }
        if (failed) break;
      }
    } finally {
      if (session != null) {
        session.onDisconnected = null;
        await session.stop();
        if (identical(_remoteSession, session)) _remoteSession = null;
      }
      // 第9项：任务汇总一条进首页历史（框架按步记录已排除
      // Skydive，避免每步规划刷屏）。
      final historyText = aiSkydiveHistoryText(
        targetName: target.name,
        instruction: instruction,
        steps: _steps,
        stopped: _stopped,
      );
      if (historyText.isNotEmpty) {
        unawaited(
          store.recordAppRun(
            sessionId: 'app:skydive:${DateTime.now().millisecondsSinceEpoch}',
            appName: app.name,
            modelId: model?.id,
            input: instruction,
            result: XboardAiAppRunResult(
              text: historyText,
              costCents: _taskCostCents,
            ),
          ),
        );
      }
      if (mounted) {
        setState(() {
          _running = false;
          _stateLabel = _stopped ? '已停止' : '待命';
        });
      }
    }
  }

  void _stop() {
    setState(() {
      _stopped = true;
      _stateLabel = '已停止';
    });
    _currentProcess?.kill();
    final session = _remoteSession;
    if (session != null) {
      session.onDisconnected = null;
      unawaited(session.stop());
    }
    _log('用户停止：后续动作已作废，已执行步骤保留记录。');
  }

  Future<void> _openSystemSettings() async {
    if (!Platform.isMacOS) return;
    final pane = _screenshotOk == false
        ? 'Privacy_ScreenCapture'
        : 'Privacy_Accessibility';
    await Process.run('open', [
      'x-apple.systempreferences:com.apple.preference.security?$pane',
    ]);
  }

  Widget _targetRow(AiSkydiveTarget target) {
    final selected = target.id == _selectedId;
    final status = target.isLocal
        ? (_checking
              ? '正在检测权限…'
              : _localReady
              ? '已就绪：可控制这台电脑'
              : '未就绪：${_checkNote ?? '点重新检测查看原因'}')
        : (_remoteStatus[target.id] ??
              ((_tokens[target.id] ?? '').isNotEmpty
                  ? '已配对，未测试连接'
                  : '未配对：点「编辑」填配对码'));
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _selectTarget(target.id),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${selected ? '● ' : '○ '}${target.name}',
                    style: AppTextStyle.subheadline.of(
                      context,
                      emphasized: selected,
                    ),
                  ),
                  Text(
                    target.isLocal
                        ? status
                        : '${target.address}:${target.port} · $status',
                    style: AppTextStyle.caption1
                        .of(context)
                        .copyWith(color: context.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
          if (!target.isLocal) ...[
            TextButton(
              onPressed: _running
                  ? null
                  : () => unawaited(_probeRemote(target)),
              child: const Text('测试'),
            ),
            TextButton(
              onPressed: _running ? null : () => unawaited(_editTarget(target)),
              child: const Text('编辑'),
            ),
            TextButton(
              onPressed: _running ? null : () => _deleteTarget(target),
              child: const Text('删除'),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!aiSkydiveIsDesktop) {
      return appScaffold(
        body: pageList([
          sectionTitle('Skydive'),
          replyBlock('请到电脑端使用：iOS/Android 沙盒不允许控制其他应用。'),
        ]),
      );
    }
    return appScaffold(
      onHistory: () => unawaited(
        showHistory(
          onReuse: (item) => setState(() => _input.text = item.title),
        ),
      ),
      body: pageList([
        sectionTitle('连接哪台电脑'),
        _targetRow(_localTarget),
        for (final target in _targets) _targetRow(target),
        actionButtons([
          ('添加电脑', _running ? null : () => unawaited(_editTarget())),
          (
            _checking ? '检测中…' : '重新检测本机',
            _checking ? null : () => unawaited(_probeLocal()),
          ),
          if (Platform.isMacOS && !_localReady)
            ('打开系统设置', () => unawaited(_openSystemSettings())),
        ]),
        const SizedBox(height: 8),
        smallNote(
          _selected.isLocal
              ? '当前将控制：${_selected.name}。截图与指令经 OpenHubs 网关发给所选模型规划，'
                    '动作只在这台电脑上执行；高风险动作逐项确认、不可关闭，随时可停止。'
              : '当前将控制：${_selected.name}（远程）。截图经代理回传供规划、动作逐个下发，'
                    '高风险逐项确认；断连即停，绝不会转而控制本机。',
        ),
        Row(
          children: [
            Expanded(child: Text('当前状态：$_stateLabel')),
            const Text('演练模式（只规划）'),
            Switch(
              value: _dryRun,
              onChanged: _running
                  ? null
                  : (value) {
                      setState(() => _dryRun = value);
                      unawaited(savePref('aiSkydiveDryRun', value));
                    },
            ),
          ],
        ),
        const SizedBox(height: 8),
        actionButtons([
          ('停止', _running ? _stop : null),
          (_listening ? '停止语音' : '语音指令', () => unawaited(_voice())),
        ]),
        if (_steps.isNotEmpty) ...[
          sectionTitle('任务步骤记录'),
          for (final step in _steps)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Text(step, style: AppTextStyle.footnote.of(context)),
            ),
        ],
        if (lastCostCents != null && lastCostCents! > 0)
          smallNote('模型调用扣费 ${formatCents(lastCostCents!)}（本地固定动作不计费）'),
      ]),
      bottom: inputBar(
        controller: _input,
        sendLabel: '执行',
        leading: [
          barIconButton(AppGlyphs.mic, '语音指令', () => unawaited(_voice())),
        ],
        onSend: () => unawaited(_runTask()),
      ),
    );
  }
}
