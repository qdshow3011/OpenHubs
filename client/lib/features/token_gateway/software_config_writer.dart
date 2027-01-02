import 'dart:convert';
import 'dart:io';

import 'token_gateway_models.dart';

class ConfigPlan {
  const ConfigPlan({
    required this.target,
    required this.diff,
    required this.apply,
    required this.undo,
  });

  final String target;
  final String diff;
  final Future<String> Function() apply;
  final Future<void> Function(String backupPath) undo;
}

String get _home =>
    Platform.environment['HOME'] ?? Platform.environment['USERPROFILE'] ?? '';

String _stamp() {
  final now = DateTime.now();
  String two(int value) => value.toString().padLeft(2, '0');
  return '${now.year}${two(now.month)}${two(now.day)}'
      '${two(now.hour)}${two(now.minute)}${two(now.second)}';
}

Future<String> _backup(File file) async {
  if (!await file.exists()) return '';
  final backup = File('${file.path}.bak-${_stamp()}');
  await file.copy(backup.path);
  return backup.path;
}

Future<void> _restore(File file, String backupPath) async {
  if (backupPath.isNotEmpty && await File(backupPath).exists()) {
    await File(backupPath).copy(file.path);
  } else if (await file.exists()) {
    await file.delete();
  }
}

bool get isDesktop =>
    Platform.isWindows || Platform.isMacOS || Platform.isLinux;

Future<bool> detectSoftware(SoftwareEntry software) async {
  if (!isDesktop) return false;
  final home = _home;
  final candidates = switch (software.id) {
    'claude-code' => ['$home/.claude'],
    'codex' => ['$home/.codex'],
    'cursor' => ['$home/.cursor'],
    'cline' || 'roo-code' => ['$home/.config/Code/User/globalStorage'],
    'continue' => ['$home/.continue'],
    'opencode' => ['$home/.config/opencode', '$home/.opencode'],
    'aider' => ['$home/.aider.conf.yml'],
    'windsurf' => ['$home/.windsurf'],
    'trae' => ['$home/.trae'],
    'zed' => ['$home/.config/zed'],
    'cherry-studio' => [
      '$home/.config/CherryStudio',
      '$home/Library/Application Support/CherryStudio',
      '$home/AppData/Roaming/CherryStudio',
    ],
    'chatbox' => [
      '$home/.config/Chatbox',
      '$home/Library/Application Support/xyz.chatboxapp.app',
      '$home/AppData/Roaming/xyz.chatboxapp.app',
    ],
    'jan' => ['$home/jan', '$home/.config/Jan'],
    'lm-studio' => ['$home/.lmstudio'],
    'anythingllm' => ['$home/.config/anythingllm'],
    'workbuddy' => [
      '$home/.workbuddy',
      '$home/.workbuddy-ai',
      '$home/.codebuddy',
    ],
    'env-vars' || 'python-sdk' || 'node-sdk' => [home],
    _ => const <String>[],
  };
  for (final path in candidates) {
    if (path.isEmpty) continue;
    if (await FileSystemEntity.type(path) != FileSystemEntityType.notFound) {
      return true;
    }
  }
  return false;
}

Future<ConfigPlan?> buildConfigPlan(
  SoftwareEntry software, {
  required String apiKey,
  required String model,
}) async {
  if (!isDesktop) return null;
  return switch (software.id) {
    'claude-code' => _claudePlan(apiKey),
    'codex' => _codexPlan(apiKey),
    'env-vars' => _envPlan(apiKey),
    // 完善方案3第4项升档真自动（配置文件合并写入，.bak 备份，
    // 只动 OpenHubs 键，可撤销；真机逐款验证待验）.
    'continue' => _continuePlan(apiKey),
    'opencode' => _opencodePlan(apiKey),
    'aider' => _aiderPlan(apiKey),
    _ => null,
  };
}

Future<ConfigPlan> _claudePlan(String apiKey) async {
  final file = File('$_home/.claude/settings.json');
  final oldText = await file.exists() ? await file.readAsString() : '';
  Map<String, Object?> existing = {};
  if (oldText.trim().isNotEmpty) {
    try {
      final decoded = jsonDecode(oldText);
      if (decoded is Map) existing = Map<String, Object?>.from(decoded);
    } catch (_) {}
  }
  final merged = mergeClaudeSettings(
    existing,
    rootUrl: tokenGatewayLocalRootUrl,
    apiKey: apiKey,
  );
  final newText = '${const JsonEncoder.withIndent('  ').convert(merged)}\n';
  return ConfigPlan(
    target: file.path,
    diff: diffPreview(oldText, newText),
    apply: () async {
      final backup = await _backup(file);
      await file.parent.create(recursive: true);
      await file.writeAsString(newText);
      return backup;
    },
    undo: (backupPath) => _restore(file, backupPath),
  );
}

Future<ConfigPlan> _codexPlan(String apiKey) async {
  final file = File('$_home/.codex/config.toml');
  final oldText = await file.exists() ? await file.readAsString() : '';
  final newText = mergeCodexToml(
    oldText,
    baseUrl: tokenGatewayLocalBaseUrl,
    apiKey: apiKey,
  );
  return ConfigPlan(
    target: file.path,
    diff: diffPreview(oldText, newText),
    apply: () async {
      final backup = await _backup(file);
      await file.parent.create(recursive: true);
      await file.writeAsString(newText);
      return backup;
    },
    undo: (backupPath) => _restore(file, backupPath),
  );
}

Future<ConfigPlan> _envPlan(String apiKey) async {
  final vars = gatewayEnvVars(
    baseUrl: tokenGatewayLocalBaseUrl,
    rootUrl: tokenGatewayLocalRootUrl,
    apiKey: apiKey,
  );
  if (Platform.isWindows) {
    final oldValues = <String, String>{};
    for (final name in vars.keys) {
      final result = await Process.run('reg', [
        'query',
        r'HKCU\Environment',
        '/v',
        name,
      ]);
      final match = RegExp(
        '$name\\s+REG_\\w+\\s+(.+)',
      ).firstMatch('${result.stdout}');
      oldValues[name] = match?.group(1)?.trim() ?? '';
    }
    final diff = [
      for (final entry in vars.entries)
        '${entry.key}: '
            '${oldValues[entry.key]!.isEmpty ? '（未设置）' : oldValues[entry.key]}'
            ' -> ${entry.value}',
    ].join('\n');
    final backupFile = File('$_home/.openhubs/env-backup-${_stamp()}.json');
    return ConfigPlan(
      target: r'HKCU\Environment（用户环境变量，新开终端生效）',
      diff: diff,
      apply: () async {
        await backupFile.parent.create(recursive: true);
        await backupFile.writeAsString(jsonEncode(oldValues));
        for (final entry in vars.entries) {
          final result = await Process.run('reg', [
            'add',
            r'HKCU\Environment',
            '/v',
            entry.key,
            '/t',
            'REG_SZ',
            '/d',
            entry.value,
            '/f',
          ]);
          if (result.exitCode != 0) {
            throw ProcessException(
              'reg',
              const [],
              '${result.stderr}',
              result.exitCode,
            );
          }
        }
        return backupFile.path;
      },
      undo: (backupPath) async {
        Map<String, Object?> old = {};
        if (backupPath.isNotEmpty && await File(backupPath).exists()) {
          final decoded = jsonDecode(await File(backupPath).readAsString());
          if (decoded is Map) old = Map<String, Object?>.from(decoded);
        }
        for (final name in vars.keys) {
          final value = '${old[name] ?? ''}';
          if (value.isEmpty) {
            await Process.run('reg', [
              'delete',
              r'HKCU\Environment',
              '/v',
              name,
              '/f',
            ]);
          } else {
            await Process.run('reg', [
              'add',
              r'HKCU\Environment',
              '/v',
              name,
              '/t',
              'REG_SZ',
              '/d',
              value,
              '/f',
            ]);
          }
        }
      },
    );
  }
  final file = File('$_home/.openhubs/env.sh');
  final oldText = await file.exists() ? await file.readAsString() : '';
  final newText =
      '# OpenHubs Token 网关环境变量：source ~/.openhubs/env.sh\n'
      '${vars.entries.map((entry) => "export ${entry.key}='${entry.value}'").join('\n')}\n';
  return ConfigPlan(
    target: '${file.path}（新终端执行 source 后生效）',
    diff: diffPreview(oldText, newText),
    apply: () async {
      final backup = await _backup(file);
      await file.parent.create(recursive: true);
      await file.writeAsString(newText);
      return backup;
    },
    undo: (backupPath) => _restore(file, backupPath),
  );
}

Future<ConfigPlan> _filePlan(File file, String newText, String oldText) async {
  return ConfigPlan(
    target: file.path,
    diff: diffPreview(oldText, newText),
    apply: () async {
      final backup = await _backup(file);
      await file.parent.create(recursive: true);
      await file.writeAsString(newText);
      return backup;
    },
    undo: (backupPath) => _restore(file, backupPath),
  );
}

Future<ConfigPlan> _continuePlan(String apiKey) async {
  final file = File('$_home/.continue/config.yaml');
  final oldText = await file.exists() ? await file.readAsString() : '';
  return _filePlan(
    file,
    mergeContinueYaml(
      oldText,
      baseUrl: tokenGatewayLocalBaseUrl,
      apiKey: apiKey,
    ),
    oldText,
  );
}

Future<ConfigPlan?> _opencodePlan(String apiKey) async {
  final candidates = [
    File('$_home/.config/opencode/opencode.json'),
    File('$_home/.opencode/opencode.json'),
  ];
  var file = candidates.first;
  for (final candidate in candidates) {
    if (await candidate.exists()) {
      file = candidate;
      break;
    }
  }
  final oldText = await file.exists() ? await file.readAsString() : '';
  Map<String, Object?> existing = {};
  if (oldText.trim().isNotEmpty) {
    try {
      final decoded = jsonDecode(oldText);
      if (decoded is! Map) return null;
      existing = Map<String, Object?>.from(decoded);
    } catch (_) {
      // JSONC with comments: external merge could corrupt it,
      // fall back to guided paste instead of guessing.
      return null;
    }
  }
  final merged = mergeOpencodeConfig(
    existing,
    baseUrl: tokenGatewayLocalBaseUrl,
    apiKey: apiKey,
  );
  return _filePlan(
    file,
    '${const JsonEncoder.withIndent('  ').convert(merged)}\n',
    oldText,
  );
}

Future<ConfigPlan> _aiderPlan(String apiKey) async {
  final file = File('$_home/.aider.conf.yml');
  final oldText = await file.exists() ? await file.readAsString() : '';
  return _filePlan(
    file,
    mergeAiderYaml(oldText, baseUrl: tokenGatewayLocalBaseUrl, apiKey: apiKey),
    oldText,
  );
}

Future<void> undoConfig(
  SoftwareEntry software, {
  required String backupPath,
  required String apiKey,
  required String model,
}) async {
  final plan = await buildConfigPlan(software, apiKey: apiKey, model: model);
  await plan?.undo(backupPath);
}
