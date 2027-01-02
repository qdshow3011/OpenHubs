import 'dart:convert';

const tokenGatewayPort = 3011;
const tokenGatewayLocalBaseUrl = 'http://127.0.0.1:$tokenGatewayPort/v1';
const tokenGatewayLocalRootUrl = 'http://127.0.0.1:$tokenGatewayPort';
const tokenGatewayCloudBaseUrl = 'https://ad3011.getopenhubs.com/v1';
const tokenGatewayVirtualModel = 'openhubs-auto';

class GatewayModel {
  const GatewayModel({
    required this.id,
    required this.name,
    this.vendor = '',
    this.tags = const [],
    this.context = 0,
    this.available = true,
    this.rank = 0,
  });

  factory GatewayModel.fromJson(Map<String, Object?> json) {
    List<String> strings(Object? raw) => raw is List
        ? [
            for (final item in raw) '$item'.trim(),
          ].where((item) => item.isNotEmpty).toList()
        : const [];
    final contextRaw = json['context_length'] ?? json['context'];
    return GatewayModel(
      id: '${json['id'] ?? ''}'.trim(),
      name: '${json['name'] ?? json['id'] ?? ''}'.trim(),
      vendor: '${json['company'] ?? json['provider'] ?? json['vendor'] ?? ''}'
          .trim(),
      tags: {
        ...strings(json['tags']),
        ...strings(json['capabilities']),
      }.toList(),
      context: contextRaw is num
          ? contextRaw.toInt()
          : int.tryParse('$contextRaw') ?? 0,
      available: json['available'] != false,
      rank: json['rank'] is num ? (json['rank'] as num).toInt() : 0,
    );
  }

  final String id;
  final String name;
  final String vendor;
  final List<String> tags;
  final int context;
  final bool available;
  final int rank;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'vendor': vendor,
    'tags': tags,
    'context_length': context,
    'available': available,
    'rank': rank,
  };

  String get contextLabel {
    if (context <= 0) return '';
    if (context >= 1000000) {
      final value = context / 1000000;
      return '${value.toStringAsFixed(value % 1 == 0 ? 0 : 1)}M 上下文';
    }
    if (context >= 1000) return '${(context / 1000).round()}K 上下文';
    return '$context 上下文';
  }
}

class ModelCategories {
  const ModelCategories({
    this.version = 0,
    this.updatedAt = '',
    this.top = const [],
    this.value = const [],
    this.free = const [],
    this.image = const [],
    this.video = const [],
    this.fetchedAt,
  });

  factory ModelCategories.fromJson(Map<String, Object?> json) {
    final data = json['data'] is Map
        ? Map<String, Object?>.from(json['data'] as Map)
        : json;
    final categoriesRaw = data['categories'];
    final categories = categoriesRaw is Map
        ? Map<String, Object?>.from(categoriesRaw)
        : const <String, Object?>{};
    final grouped = <String, Object?>{};
    if (categoriesRaw is List) {
      for (final entry in categoriesRaw) {
        if (entry is Map) {
          grouped['${entry['key'] ?? ''}'] = entry['models'];
        }
      }
    }
    List<GatewayModel> parse(String key, [List<String> aliases = const []]) {
      Object? raw = data[key] ?? categories[key] ?? grouped[key];
      for (final alias in aliases) {
        if (raw is List && raw.isNotEmpty) break;
        raw = data[alias] ?? categories[alias] ?? grouped[alias];
      }
      if (raw is! List) return const [];
      return [
        for (final item in raw)
          if (item is Map)
            GatewayModel.fromJson(Map<String, Object?>.from(item)),
      ].where((model) => model.id.isNotEmpty).take(20).toList();
    }

    return ModelCategories(
      version: data['version'] is num
          ? (data['version'] as num).toInt()
          : int.tryParse('${data['version'] ?? ''}') ?? 0,
      updatedAt: '${data['updated_at'] ?? ''}',
      top: parse('top'),
      value: parse('value'),
      free: parse('free'),
      image: parse('image', const ['images', 'image_models', 'picture']),
      video: parse('video', const ['videos', 'video_models']),
      fetchedAt: data['fetched_at'] is String
          ? DateTime.tryParse(data['fetched_at'] as String)
          : null,
    );
  }

  final int version;
  final String updatedAt;
  final List<GatewayModel> top;
  final List<GatewayModel> value;
  final List<GatewayModel> free;
  final List<GatewayModel> image;
  final List<GatewayModel> video;
  final DateTime? fetchedAt;

  bool get isEmpty =>
      top.isEmpty &&
      value.isEmpty &&
      free.isEmpty &&
      image.isEmpty &&
      video.isEmpty;
  List<GatewayModel> get all => [...top, ...value, ...free, ...image, ...video];

  String categoryOf(String modelId) {
    if (top.any((model) => model.id == modelId)) return 'top';
    if (value.any((model) => model.id == modelId)) return 'value';
    if (free.any((model) => model.id == modelId)) return 'free';
    if (image.any((model) => model.id == modelId)) return 'image';
    if (video.any((model) => model.id == modelId)) return 'video';
    return '';
  }

  GatewayModel? byId(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final model in all) {
      if (model.id == id) return model;
    }
    return null;
  }

  Map<String, Object?> toJson() => {
    'version': version,
    'updated_at': updatedAt,
    'fetched_at': fetchedAt?.toIso8601String(),
    'categories': {
      'top': [for (final model in top) model.toJson()],
      'value': [for (final model in value) model.toJson()],
      'free': [for (final model in free) model.toJson()],
      'image': [for (final model in image) model.toJson()],
      'video': [for (final model in video) model.toJson()],
    },
  };

  ModelCategories withFetchedAt(DateTime time) => ModelCategories(
    version: version,
    updatedAt: updatedAt,
    top: top,
    value: value,
    free: free,
    image: image,
    video: video,
    fetchedAt: time,
  );
}

String resolveGatewayModel({
  required String? requested,
  required String? selected,
  required bool forceSelected,
  required Set<String> knownModelIds,
}) {
  final pick = (selected ?? '').trim();
  final ask = (requested ?? '').trim();
  if (pick.isEmpty) return ask;
  if (forceSelected) return pick;
  if (ask.isEmpty || ask == tokenGatewayVirtualModel) return pick;
  if (knownModelIds.contains(ask)) return ask;
  return pick;
}

enum SoftwareLevel { auto, guided }

class SoftwareEntry {
  const SoftwareEntry({
    required this.id,
    required this.name,
    required this.group,
    required this.level,
    required this.homepage,
    this.writesRealModel = false,
    this.desktopOnly = false,
    this.guide = '',
  });

  final String id;
  final String name;
  final String group;
  final SoftwareLevel level;
  final String homepage;
  final bool writesRealModel;
  final bool desktopOnly;
  final String guide;

  String get levelLabel => level == SoftwareLevel.auto ? '真自动' : '引导粘贴·需粘贴一次';
  String get modelNameLabel =>
      writesRealModel ? '写入真实模型名' : '写入虚拟名 openhubs-auto';
}

const tokenGatewaySoftware = <SoftwareEntry>[
  SoftwareEntry(
    id: 'claude-code',
    name: 'Claude Code',
    group: 'AI 编程工具',
    level: SoftwareLevel.auto,
    homepage: 'https://docs.anthropic.com/en/docs/claude-code',
    desktopOnly: true,
  ),
  SoftwareEntry(
    id: 'codex',
    name: 'Codex',
    group: 'AI 编程工具',
    level: SoftwareLevel.auto,
    homepage: 'https://developers.openai.com/codex',
    desktopOnly: true,
  ),
  SoftwareEntry(
    id: 'cursor',
    name: 'Cursor',
    group: 'AI 编程工具',
    level: SoftwareLevel.guided,
    homepage: 'https://cursor.com',
    desktopOnly: true,
    guide:
        'Cursor Settings → Models：填 OpenAI API Key，'
        'Override OpenAI Base URL 填本地地址，模型填 openhubs-auto。',
  ),
  SoftwareEntry(
    id: 'cline',
    name: 'Cline',
    group: 'AI 编程工具',
    level: SoftwareLevel.guided,
    homepage: 'https://cline.bot',
    desktopOnly: true,
    guide:
        'Cline 设置：API Provider 选 OpenAI Compatible，'
        '填 Base URL、API Key 与 Model ID（openhubs-auto）。',
  ),
  SoftwareEntry(
    id: 'roo-code',
    name: 'Roo Code',
    group: 'AI 编程工具',
    level: SoftwareLevel.guided,
    homepage: 'https://roocode.com',
    desktopOnly: true,
    guide:
        'Roo Code 设置：API Provider 选 OpenAI Compatible，'
        '填 Base URL、API Key 与模型 openhubs-auto。',
  ),
  SoftwareEntry(
    id: 'continue',
    name: 'Continue',
    group: 'AI 编程工具',
    level: SoftwareLevel.auto,
    homepage: 'https://continue.dev',
    desktopOnly: true,
    guide:
        'Continue 配置 models 中新增 OpenAI 兼容模型：'
        'apiBase 填本地地址、apiKey 填密钥、model 填 openhubs-auto。',
  ),
  SoftwareEntry(
    id: 'opencode',
    name: 'opencode',
    group: 'AI 编程工具',
    level: SoftwareLevel.auto,
    homepage: 'https://opencode.ai',
    desktopOnly: true,
    guide:
        'opencode 配置新增 OpenAI 兼容 provider：'
        'baseURL 填本地地址、apiKey 填密钥、模型填 openhubs-auto。',
  ),
  SoftwareEntry(
    id: 'aider',
    name: 'Aider',
    group: 'AI 编程工具',
    level: SoftwareLevel.auto,
    homepage: 'https://aider.chat',
    desktopOnly: true,
    guide:
        '终端设置 OPENAI_API_BASE 与 OPENAI_API_KEY 后，'
        '以 --model openai/openhubs-auto 启动 Aider。',
  ),
  SoftwareEntry(
    id: 'windsurf',
    name: 'Windsurf',
    group: 'AI 编程工具',
    level: SoftwareLevel.guided,
    homepage: 'https://windsurf.com',
    desktopOnly: true,
    guide:
        'Windsurf 设置中如提供自定义 OpenAI 兼容模型入口，'
        '填本地地址、密钥与 openhubs-auto；无入口则该版本不支持。',
  ),
  SoftwareEntry(
    id: 'trae',
    name: 'Trae',
    group: 'AI 编程工具',
    level: SoftwareLevel.guided,
    homepage: 'https://www.trae.ai',
    desktopOnly: true,
    guide:
        'Trae 设置 → 模型 → 添加自定义模型：供应商选 OpenAI 兼容，'
        '填本地地址、密钥与 openhubs-auto。',
  ),
  SoftwareEntry(
    id: 'zed',
    name: 'Zed',
    group: 'AI 编程工具',
    level: SoftwareLevel.guided,
    homepage: 'https://zed.dev',
    desktopOnly: true,
    guide:
        '维持引导粘贴：settings.json 为 JSONC，外部合并写入待真机核验，未验证前不冒充真自动。'
        'Zed settings.json 的 language_models.openai_compatible '
        '新增 provider：api_url 填本地地址，模型填 openhubs-auto。',
  ),
  SoftwareEntry(
    id: 'cherry-studio',
    name: 'Cherry Studio',
    group: 'AI 聊天客户端',
    level: SoftwareLevel.auto,
    homepage: 'https://cherry-ai.com',
    desktopOnly: true,
  ),
  SoftwareEntry(
    id: 'chatbox',
    name: 'Chatbox',
    group: 'AI 聊天客户端',
    level: SoftwareLevel.guided,
    homepage: 'https://chatboxai.app',
    guide:
        '维持引导粘贴：本地配置存储位置待真机核验，未验证前不冒充真自动。'
        'Chatbox 设置 → 模型供应商 → OpenAI API 兼容：'
        '填 API 域名（本地地址）、密钥，模型填 openhubs-auto。',
  ),
  SoftwareEntry(
    id: 'nextchat',
    name: 'NextChat',
    group: 'AI 聊天客户端',
    level: SoftwareLevel.guided,
    homepage: 'https://nextchat.club',
    guide:
        'NextChat 设置：接口地址填本地地址、密钥填本地密钥，'
        '自定义模型填 openhubs-auto。',
  ),
  SoftwareEntry(
    id: 'lobechat',
    name: 'LobeChat',
    group: 'AI 聊天客户端',
    level: SoftwareLevel.guided,
    homepage: 'https://lobechat.com',
    guide:
        'LobeChat 设置 → 语言模型 → OpenAI：代理地址填本地地址、'
        '密钥填本地密钥，模型填 openhubs-auto。',
  ),
  SoftwareEntry(
    id: 'jan',
    name: 'Jan',
    group: 'AI 聊天客户端',
    level: SoftwareLevel.guided,
    homepage: 'https://jan.ai',
    desktopOnly: true,
    guide:
        '维持引导粘贴：本地配置目录待真机核验，未验证前不冒充真自动。'
        'Jan 设置 → Model Providers 新增 OpenAI 兼容 provider：'
        '填本地地址、密钥与 openhubs-auto。',
  ),
  SoftwareEntry(
    id: 'lm-studio',
    name: 'LM Studio',
    group: 'AI 聊天客户端',
    level: SoftwareLevel.guided,
    homepage: 'https://lmstudio.ai',
    desktopOnly: true,
    guide:
        '维持引导粘贴：远程 provider 配置入口待真机核验，未验证前不冒充真自动。'
        'LM Studio 如提供远程 OpenAI 兼容 provider 入口，'
        '填本地地址与密钥；本地模型服务与本网关互不替代。',
  ),
  SoftwareEntry(
    id: 'open-webui',
    name: 'Open WebUI',
    group: 'AI 聊天客户端',
    level: SoftwareLevel.guided,
    homepage: 'https://openwebui.com',
    guide:
        'Open WebUI 管理员设置 → 外部连接 → OpenAI API：'
        'URL 填本地地址、密钥填本地密钥。',
  ),
  SoftwareEntry(
    id: 'anythingllm',
    name: 'AnythingLLM',
    group: 'AI 聊天客户端',
    level: SoftwareLevel.guided,
    homepage: 'https://anythingllm.com',
    desktopOnly: true,
    guide:
        'AnythingLLM 设置 → LLM 首选项选 Generic OpenAI：'
        '填本地地址、密钥与 openhubs-auto。',
  ),
  SoftwareEntry(
    id: 'workbuddy',
    name: 'WorkBuddy',
    group: 'AI 办公/Agent 工具',
    level: SoftwareLevel.guided,
    homepage: 'https://cloud.tencent.com/product/codebuddy',
    desktopOnly: true,
    writesRealModel: true,
    guide:
        '维持引导粘贴：models.json 路径随版本而异、辅助任务模型切换须真机核验，未验证前不冒充真自动。'
        'WorkBuddy 设置 → 模型 → 添加模型，供应商选「自定义」：'
        'Base URL 填到 /v1 为止（本地地址）、API Key 填本地密钥、'
        '模型名填选定模型真实名；高级项 OpenAI Responses API 保持不勾选。'
        '测试连接通过后保存、彻底重启、新建对话，在模型选择器'
        '「自定义模型」分组手动选中（勿误选同名内置模型、勿选 Auto）。'
        '务必再把设置页底部「辅助任务模型」切到该自定义模型，'
        '否则仍消耗 WorkBuddy 官方积分。',
  ),
  SoftwareEntry(
    id: 'dify',
    name: 'Dify',
    group: '自动化/开发平台',
    level: SoftwareLevel.guided,
    homepage: 'https://dify.ai',
    guide:
        'Dify 设置 → 模型供应商 → OpenAI-API-compatible：'
        '填本地地址、密钥与 openhubs-auto。',
  ),
  SoftwareEntry(
    id: 'n8n',
    name: 'n8n',
    group: '自动化/开发平台',
    level: SoftwareLevel.guided,
    homepage: 'https://n8n.io',
    guide:
        'n8n 新建 OpenAI 凭据：Base URL 填本地地址、'
        'API Key 填本地密钥，节点模型填 openhubs-auto。',
  ),
  SoftwareEntry(
    id: 'env-vars',
    name: '通用环境变量',
    group: '脚本与 SDK',
    level: SoftwareLevel.auto,
    homepage: 'https://platform.openai.com/docs/libraries',
    desktopOnly: true,
  ),
  SoftwareEntry(
    id: 'python-sdk',
    name: 'Python OpenAI SDK 示例',
    group: '脚本与 SDK',
    level: SoftwareLevel.guided,
    homepage: 'https://github.com/openai/openai-python',
    guide: '复制示例代码到脚本中运行；地址与密钥已预填。',
  ),
  SoftwareEntry(
    id: 'node-sdk',
    name: 'Node OpenAI SDK 示例',
    group: '脚本与 SDK',
    level: SoftwareLevel.guided,
    homepage: 'https://github.com/openai/openai-node',
    guide: '复制示例代码到脚本中运行；地址与密钥已预填。',
  ),
];

String guidedConfigText(
  SoftwareEntry software, {
  required String baseUrl,
  required String apiKey,
  required String model,
}) {
  final written = software.writesRealModel ? model : tokenGatewayVirtualModel;
  return switch (software.id) {
    'python-sdk' =>
      'from openai import OpenAI\n'
          'client = OpenAI(base_url="$baseUrl", api_key="$apiKey")\n'
          'resp = client.chat.completions.create(\n'
          '    model="$written",\n'
          '    messages=[{"role": "user", "content": "你好"}],\n'
          ')\n'
          'print(resp.choices[0].message.content)',
    'node-sdk' =>
      "import OpenAI from 'openai';\n"
          "const client = new OpenAI({ baseURL: '$baseUrl', "
          "apiKey: '$apiKey' });\n"
          'const resp = await client.chat.completions.create({\n'
          "  model: '$written',\n"
          "  messages: [{ role: 'user', content: '你好' }],\n"
          '});\n'
          'console.log(resp.choices[0].message.content);',
    _ =>
      '${software.name} 配置\n'
          'Base URL: $baseUrl\n'
          'API Key: $apiKey\n'
          'Model: $written\n'
          '${software.guide}',
  };
}

String cherryStudioDeepLink({
  required String baseUrl,
  required String apiKey,
  required String model,
}) {
  final payload = jsonEncode({
    'id': 'openhubs',
    'name': 'OpenHubs',
    'type': 'openai',
    'apiKey': apiKey,
    'apiHost': baseUrl,
    'models': [tokenGatewayVirtualModel, if (model.isNotEmpty) model],
  });
  final data = base64UrlEncode(utf8.encode(payload));
  return 'cherrystudio://providers/api-keys?v=1&data=$data';
}

Map<String, Object?> mergeClaudeSettings(
  Map<String, Object?> existing, {
  required String rootUrl,
  required String apiKey,
}) {
  final result = Map<String, Object?>.from(existing);
  final env = existing['env'] is Map
      ? Map<String, Object?>.from(existing['env'] as Map)
      : <String, Object?>{};
  env['ANTHROPIC_BASE_URL'] = rootUrl;
  env['ANTHROPIC_AUTH_TOKEN'] = apiKey;
  env['ANTHROPIC_MODEL'] = tokenGatewayVirtualModel;
  result['env'] = env;
  return result;
}

String mergeCodexToml(
  String existing, {
  required String baseUrl,
  required String apiKey,
}) {
  final lines = existing.split('\n');
  final kept = <String>[];
  var inOpenHubsProvider = false;
  var inOtherTable = false;
  for (final line in lines) {
    final trimmed = line.trim();
    if (trimmed.startsWith('[')) {
      inOpenHubsProvider = trimmed == '[model_providers.openhubs]';
      inOtherTable = !inOpenHubsProvider;
      if (inOpenHubsProvider) continue;
    }
    if (inOpenHubsProvider) continue;
    if (!inOtherTable &&
        (trimmed.startsWith('model_provider') ||
            RegExp(r'^model\s*=').hasMatch(trimmed))) {
      continue;
    }
    kept.add(line);
  }
  while (kept.isNotEmpty && kept.last.trim().isEmpty) {
    kept.removeLast();
  }
  final head = kept.join('\n');
  final block =
      'model_provider = "openhubs"\n'
      'model = "$tokenGatewayVirtualModel"\n'
      '${head.isEmpty ? '' : '\n$head\n'}'
      '\n[model_providers.openhubs]\n'
      'name = "OpenHubs"\n'
      'base_url = "$baseUrl"\n'
      'experimental_bearer_token = "$apiKey"\n'
      'wire_api = "chat"\n';
  return block;
}

Map<String, String> gatewayEnvVars({
  required String baseUrl,
  required String rootUrl,
  required String apiKey,
}) => {
  'OPENAI_BASE_URL': baseUrl,
  'OPENAI_API_KEY': apiKey,
  'ANTHROPIC_BASE_URL': rootUrl,
  'ANTHROPIC_AUTH_TOKEN': apiKey,
};

String diffPreview(String oldText, String newText) {
  final oldLines = oldText.split('\n').toSet();
  final newLines = newText.split('\n');
  final removed = oldText
      .split('\n')
      .where((line) => line.trim().isNotEmpty && !newLines.contains(line));
  final added = newLines.where(
    (line) => line.trim().isNotEmpty && !oldLines.contains(line),
  );
  final buffer = StringBuffer();
  for (final line in removed.take(20)) {
    buffer.writeln('- $line');
  }
  for (final line in added.take(30)) {
    buffer.writeln('+ $line');
  }
  if (buffer.isEmpty) return '（与现有配置相同，无变更）';
  return buffer.toString().trimRight();
}

/// Continue ~/.continue/config.yaml merge （完善方案3第4项升档）:
/// inserts/replaces only the OpenHubs model block, other models
/// and keys untouched. Marker comment identifies our block.
String mergeContinueYaml(
  String existing, {
  required String baseUrl,
  required String apiKey,
}) {
  final block = [
    '  # openhubs',
    '  - name: OpenHubs',
    '    provider: openai',
    '    model: $tokenGatewayVirtualModel',
    '    apiBase: $baseUrl',
    '    apiKey: $apiKey',
    '    roles: [chat, edit, apply]',
  ];
  final lines = existing.split('\n');
  final marker = lines.indexWhere((line) => line.trim() == '# openhubs');
  if (marker >= 0) {
    var end = marker + 1;
    while (end < lines.length &&
        (lines[end].startsWith('    ') ||
            lines[end].startsWith('  - name: OpenHubs') ||
            lines[end].trim().isEmpty)) {
      end++;
    }
    lines.replaceRange(marker, end, block);
    return lines.join('\n');
  }
  final modelsAt = lines.indexWhere((line) => line.trim() == 'models:');
  if (modelsAt >= 0) {
    lines.insertAll(modelsAt + 1, block);
    return lines.join('\n');
  }
  final head = existing.trim().isEmpty
      ? 'name: OpenHubs\nversion: 1.0.0\nschema: v1\n'
      : '${existing.trimRight()}\n';
  return '$head'
      'models:\n'
      '${block.join('\n')}\n';
}

/// opencode opencode.json merge: provider.openhubs only, sets it
/// as the default model; other providers untouched.
Map<String, Object?> mergeOpencodeConfig(
  Map<String, Object?> existing, {
  required String baseUrl,
  required String apiKey,
}) {
  final result = Map<String, Object?>.from(existing);
  final provider = existing['provider'] is Map
      ? Map<String, Object?>.from(existing['provider'] as Map)
      : <String, Object?>{};
  provider['openhubs'] = {
    'npm': '@ai-sdk/openai-compatible',
    'name': 'OpenHubs',
    'options': {'baseURL': baseUrl, 'apiKey': apiKey},
    'models': {
      tokenGatewayVirtualModel: {'name': 'OpenHubs'},
    },
  };
  result['provider'] = provider;
  result['model'] = 'openhubs/$tokenGatewayVirtualModel';
  result.putIfAbsent(r'$schema', () => 'https://opencode.ai/config.json');
  return result;
}

/// Aider ~/.aider.conf.yml merge: top-level keys only, other
/// lines (comments included) untouched.
String mergeAiderYaml(
  String existing, {
  required String baseUrl,
  required String apiKey,
}) {
  final wanted = <String, String>{
    'model': 'openai/$tokenGatewayVirtualModel',
    'openai-api-base': baseUrl,
    'openai-api-key': apiKey,
  };
  final lines = existing.split('\n');
  final seen = <String>{};
  for (var i = 0; i < lines.length; i++) {
    final match = RegExp(r'^([A-Za-z0-9_-]+):').firstMatch(lines[i]);
    final key = match?.group(1);
    if (key != null && wanted.containsKey(key)) {
      lines[i] = '$key: ${wanted[key]}';
      seen.add(key);
    }
  }
  final missing = [
    for (final entry in wanted.entries)
      if (!seen.contains(entry.key)) '${entry.key}: ${entry.value}',
  ];
  final head = lines.join('\n').trimRight();
  return '${head.isEmpty ? '' : '$head\n'}'
      '${missing.isEmpty ? '' : '${missing.join('\n')}\n'}';
}
