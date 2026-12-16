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
import 'models.dart';

bool get aiSkydiveIsDesktop =>
    Platform.isMacOS || Platform.isWindows || Platform.isLinux;

/// Skydive（桌面端专属）: screenshot -> server plan -> local fixed
/// actions, with the local safety gate in front of every step.
/// BestHubs 自有功能，与 OpenAI 无关，非 OpenAI 官方产品。
class AiSkydiveAppPage extends AiInternalPage {
  const AiSkydiveAppPage({
    super.key,
    required super.app,
    required super.overview,
    required super.onClose,
    super.trialLocked,
    super.balanceCents,
  });

  @override
  AiInternalPageState<AiSkydiveAppPage> createState() => _AiSkydiveState();
}

class _AiSkydiveState extends AiInternalPageState<AiSkydiveAppPage> {
  final _input = TextEditingController();
  final _speech = SpeechToText();
  var _dryRun = true;
  var _running = false;
  var _stopped = false;
  var _listening = false;
  var _stateLabel = '待命';
  var _steps = const <String>[];
  Process? _currentProcess;

  @override
  void dispose() {
    _stopped = true;
    _currentProcess?.kill();
    _input.dispose();
    unawaited(_speech.stop());
    super.dispose();
  }

  void _log(String line) {
    if (mounted) setState(() => _steps = [..._steps, line]);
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

  Future<String?> _screenshot() async {
    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}/besthubs-skydive-${DateTime.now().millisecondsSinceEpoch}.png';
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
      return 'data:image/png;base64,${base64Encode(bytes)}';
    } catch (_) {
      return null;
    }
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
              '将要执行：$description\n\n'
              '此类动作（付款/删除/发送/输密码/安装/系统设置等）必须逐项确认，'
              '该确认不可关闭、不可设为自动通过。',
            ),
          ),
        ),
      ),
    );
    return confirmed == true;
  }

  Future<bool> _executeAction(Map<String, Object?> action) async {
    final type = xboardAsString(action['type'] ?? action['action']);
    final x = xboardAsInt(action['x']);
    final y = xboardAsInt(action['y']);
    final text = xboardAsString(action['text'] ?? action['input']);
    final key = xboardAsString(action['key'] ?? action['keys']);
    final appName = xboardAsString(action['app'] ?? action['application']);
    if (_dryRun) {
      _log('Dry-run 预演：$type ${text.isEmpty ? '' : text}（未实际执行）');
      return true;
    }
    try {
      if (Platform.isMacOS) {
        final script = switch (type) {
          'click' => 'tell application "System Events" to click at {$x, $y}',
          'double_click' =>
            'tell application "System Events" to double click at {$x, $y}',
          'type' =>
            'tell application "System Events" to keystroke '
                '"${text.replaceAll('\\', '\\\\').replaceAll('"', '\\"')}"',
          'key' => 'tell application "System Events" to keystroke "$key"',
          'scroll' => 'tell application "System Events" to scroll down 5',
          'open_app' => 'tell application "$appName" to activate',
          _ => '',
        };
        if (script.isEmpty) return false;
        _currentProcess = await Process.start('osascript', ['-e', script]);
      } else if (Platform.isWindows) {
        final escaped = text.replaceAll("'", "''");
        final script = switch (type) {
          'click' || 'double_click' =>
            'Add-Type -AssemblyName System.Windows.Forms;'
                '[System.Windows.Forms.Cursor]::Position='
                'New-Object System.Drawing.Point($x,$y);'
                'Add-Type -MemberDefinition '
                '"[DllImport(\\"user32.dll\\")] public static extern void '
                'mouse_event(int f,int x,int y,int d,int e);" '
                '-Name M -Namespace W;'
                '[W.M]::mouse_event(0x02,0,0,0,0);[W.M]::mouse_event(0x04,0,0,0,0);'
                '${type == 'double_click' ? '[W.M]::mouse_event(0x02,0,0,0,0);[W.M]::mouse_event(0x04,0,0,0,0);' : ''}',
          'type' =>
            'Add-Type -AssemblyName System.Windows.Forms;'
                "[System.Windows.Forms.SendKeys]::SendWait('$escaped')",
          'key' =>
            'Add-Type -AssemblyName System.Windows.Forms;'
                "[System.Windows.Forms.SendKeys]::SendWait('{$key}')",
          'open_app' => "Start-Process '$appName'",
          _ => '',
        };
        if (script.isEmpty) return false;
        _currentProcess = await Process.start('powershell', [
          '-NoProfile',
          '-Command',
          script,
        ]);
      } else if (Platform.isLinux) {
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
          'key' => ['key', key],
          'scroll' => ['click', '5'],
          'open_app' => null,
          _ => const <String>[],
        };
        if (type == 'open_app') {
          _currentProcess = await Process.start(appName, const []);
        } else if (args == null || args.isEmpty) {
          return false;
        } else {
          _currentProcess = await Process.start('xdotool', args);
        }
      } else {
        return false;
      }
      final exitCode = await _currentProcess!.exitCode;
      _currentProcess = null;
      return exitCode == 0;
    } on ProcessException {
      _log(
        Platform.isLinux
            ? '本机缺少 xdotool，无法执行桌面动作；请安装 xdotool 后重试。'
            : '桌面动作执行工具不可用，请检查系统权限。',
      );
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> _runTask() async {
    final instruction = _input.text.trim();
    if (instruction.isEmpty || _running) return;
    if (!aiSkydiveIsDesktop) {
      dialogs.showBanner('Skydive 请到电脑端使用', level: BannerLevel.warning);
      return;
    }
    if (aiSkydiveIsForbidden(instruction)) {
      setAppError('该指令属于禁止动作清单，已直接拒绝。');
      return;
    }
    setState(() {
      _running = true;
      _stopped = false;
      _stateLabel = '感知中';
      _steps = ['指令：$instruction', if (_dryRun) 'Dry-run 只读模式：只规划不执行'];
    });
    try {
      for (var step = 1; step <= 12; step++) {
        if (_stopped || !mounted) break;
        setState(() => _stateLabel = '感知中（第 $step 步）');
        final shot = await _screenshot();
        if (shot == null) {
          _log('截图失败：请确认已授予屏幕录制权限（macOS 需在系统设置中开启）。');
          break;
        }
        if (_stopped || !mounted) break;
        setState(() => _stateLabel = '规划中（第 $step 步）');
        final result = await runInternalApp(
          instruction,
          options: {
            'mode': 'plan',
            'screenshot': shot,
            'dry_run': _dryRun,
            'step': step,
            'platform': Platform.operatingSystem,
            'history': _steps,
          },
          runningStatus: '正在感知屏幕并规划下一步…',
        );
        if (result == null || !mounted) break;
        if (result.text.isNotEmpty) _log(result.text);
        final rawActions = result.extra['actions'];
        final actions = rawActions is List
            ? [
                for (final item in rawActions)
                  ?xboardAsMap(item),
              ]
            : const <Map<String, Object?>>[];
        if (actions.isEmpty || result.extra['done'] == true) {
          _log('任务完成或无进一步动作。');
          break;
        }
        var failed = false;
        for (final action in actions) {
          if (_stopped || !mounted) break;
          final description = xboardAsString(
            action['description'] ?? action['type'] ?? action['action'],
          );
          final fullText =
              '$description ${xboardAsString(action['text'])} '
              '${xboardAsString(action['app'])}';
          if (aiSkydiveIsForbidden(fullText)) {
            _log('已拒绝禁止动作：$description');
            failed = true;
            break;
          }
          if (aiSkydiveIsHighRisk(
            fullText,
            risk: xboardAsString(action['risk']),
          )) {
            setState(() => _stateLabel = '等待确认');
            final confirmed = await _confirmHighRisk(
              '$description${xboardAsString(action['text']).isEmpty ? '' : '\n内容：${xboardAsString(action['text'])}'}',
            );
            if (!confirmed) {
              _log('用户取消高风险动作，任务停止。');
              failed = true;
              break;
            }
          }
          setState(() => _stateLabel = '执行中（第 $step 步）');
          final ok = await _executeAction(action);
          _log('${ok ? '已执行' : '执行失败'}：$description');
          if (!ok) {
            failed = true;
            break;
          }
        }
        if (failed) break;
      }
    } finally {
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
    _log('用户停止：后续动作已作废，已执行步骤保留记录。');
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
        smallNote(
          'BestHubs 自有功能，与 OpenAI 无关，非 OpenAI 官方产品。'
          '屏幕截图与语音指令会发送至所选模型供应商（经 BestHubs 网关）'
          '完成感知与规划；截图默认不落盘、不进历史同步。',
        ),
        smallNote(
          '首次启用请确认权限：屏幕录制、辅助功能（无障碍）、麦克风（语音时）。'
          '权限未齐时截图或点击会失败并在此明示。',
        ),
        Row(
          children: [
            Expanded(child: Text('当前状态：$_stateLabel')),
            const Text('Dry-run 只读'),
            Switch(
              value: _dryRun,
              onChanged: _running
                  ? null
                  : (value) => setState(() => _dryRun = value),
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
