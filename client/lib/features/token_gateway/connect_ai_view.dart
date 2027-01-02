import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/features/xboard/ai_common.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/features/xboard/view.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'software_config_writer.dart';
import 'token_gateway_controller.dart';
import 'token_gateway_models.dart';

final _gateway = TokenGatewayController.instance;

Future<String> ensureCloudKey(WidgetRef ref) async {
  await _gateway.load();
  if (_gateway.cloudKey.isNotEmpty) return _gateway.cloudKey;
  final state = ref.read(xboardProvider);
  final keys = state.aiKeys.isNotEmpty
      ? state.aiKeys
      : state.aiOverview?.keys ?? const <XboardAiKey>[];
  for (final key in keys) {
    if (key.enabled && key.secret.isNotEmpty) {
      await _gateway.setCloudKey(key.secret);
      return key.secret;
    }
  }
  if (!state.authed) return '';
  final created = await ref
      .read(xboardProvider.notifier)
      .createAiKey(name: 'Token网关本机');
  await _gateway.setCloudKey(created.secret);
  return created.secret;
}

class ConnectAiView extends ConsumerStatefulWidget {
  const ConnectAiView({super.key});

  @override
  ConsumerState<ConnectAiView> createState() => _ConnectAiViewState();
}

class _ConnectAiViewState extends ConsumerState<ConnectAiView> {
  final _expanded = <String>{};
  var _loading = true;

  @override
  void initState() {
    super.initState();
    _gateway.addListener(_onGatewayChanged);
    unawaited(_init());
  }

  @override
  void dispose() {
    _gateway.removeListener(_onGatewayChanged);
    super.dispose();
  }

  void _onGatewayChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _init() async {
    await _gateway.load();
    await ref.read(xboardProvider.notifier).init().catchError((Object _) {});
    if (ref.read(xboardProvider).authed) {
      await ref
          .read(xboardProvider.notifier)
          .refreshAiOverview()
          .catchError((Object _) {});
      await ensureCloudKey(ref).catchError((Object _) => '');
    }
    await _gateway.fetchCategories(
      panelBaseUrl: ref.read(xboardProvider).baseUrl,
    );
    await _gateway.restoreGatewayIfEnabled();
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _pickModel(GatewayModel model, String category) async {
    await _gateway.selectModel(model, category);
    if (!mounted) return;
    await BaseNavigator.push(
      context,
      SoftwareConfigPage(model: model, category: category),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(xboardProvider);
    final categories = _gateway.categories;
    // 完善方案3第4项：调用AI页面所有文字缩小2号.
    return scaledText(
      context,
      textScaleMinus2,
      Scaffold(
        title: localizeZh('OpenHubs-调用 AI'),
        body: ListView(
          padding: context.listInsets.page().copyWith(
            top: context.sectionsTopPadding,
            bottom: 20 + context.bottomInset,
          ),
          children: [
            _statusSection(context, state),
            if (!state.authed)
              generateSection(
                items: [
                  DecorationListItem(
                    leading: const GlyphIcon(AppGlyphs.account),
                    title: Text(localizeZh('登录后使用调用AI')),
                    subtitle: Text(localizeZh('有余额即可用，计费走 OpenHubs 余额')),
                    onPressed: () => unawaited(
                      BaseNavigator.push(context, const XboardView()),
                    ),
                  ),
                ],
              ),
            if (_gateway.selectedModelId == null)
              generateSection(
                items: [
                  DecorationListItem(
                    leading: const GlyphIcon(AppGlyphs.sparkle),
                    title: Text(localizeZh('先选一个模型')),
                    subtitle: Text(
                      localizeZh('无默认模型；选定后其他软件用 openhubs-auto 接入，换模型无感'),
                    ),
                  ),
                ],
              ),
            if (categories == null)
              generateSection(
                items: [
                  DecorationListItem(
                    leading: const GlyphIcon(AppGlyphs.warning),
                    title: Text(
                      localizeZh(_loading ? '正在同步模型名单…' : '模型名单拉取失败'),
                    ),
                    subtitle: Text(
                      localizeZh(
                        _loading
                            ? '从管理后台同步五类各 20 个模型'
                            : '无缓存可用，未显示假名单。${_gateway.categoriesError ?? ''}',
                      ),
                    ),
                    trailing: _loading ? null : Text(localizeZh('重试')),
                    onPressed: _loading ? null : () => unawaited(_init()),
                  ),
                ],
              )
            else ...[
              if (_gateway.categoriesFromCache ||
                  _gateway.categoriesError != null)
                generateSection(
                  items: [
                    DecorationListItem(
                      leading: const GlyphIcon(AppGlyphs.sync),
                      title: Text(localizeZh('离线名单')),
                      subtitle: Text(
                        localizeZh(
                          '名单更新于 ${categories.updatedAt.isEmpty ? (categories.fetchedAt?.toLocal().toString() ?? '未知') : categories.updatedAt}'
                          '${_gateway.categoriesError == null ? '' : '，本次同步失败'}',
                        ),
                      ),
                      trailing: Text(localizeZh('重试')),
                      onPressed: () => unawaited(_init()),
                    ),
                  ],
                ),
              _categorySection(context, 'top', '顶级大模型', categories.top),
              _categorySection(context, 'value', '性价比大模型', categories.value),
              _categorySection(context, 'free', '免费大模型', categories.free),
              _categorySection(context, 'image', '图像大模型', categories.image),
              _categorySection(context, 'video', '视频大模型', categories.video),
            ],
          ],
        ),
      ),
    );
  }

  // 完善方案4第12项：区块标题+1号（升minus1档），非标题仍minus2档不变.
  // context在页面scaledText之外，故标题档位按绝对系数给.
  Widget _titledSection(
    BuildContext context,
    String title,
    List<Widget> items,
  ) {
    return Column(
      children: [
        scaledText(context, 1, ListHeader(title: localizeZh(title))),
        generateSection(items: items, atTop: true),
      ],
    );
  }

  String _gatewaySubtitle() {
    if (_gateway.running) {
      final peak = _gateway.iosPeakFootprintMb;
      return _gateway.isIos
          ? '本地网关运行中 $tokenGatewayLocalBaseUrl'
                '${peak == null ? '' : ' · 扩展内存峰值 ${peak.toStringAsFixed(1)}MB'}'
          : '监听中 $tokenGatewayLocalBaseUrl · 今日请求 ${_gateway.todayRequests}';
    }
    final error = _gateway.gatewayError;
    if (error != null && error.isNotEmpty) return error;
    return _gateway.isIos
        ? '已关闭；开启需先开联网/VPN，软件暂用云端地址'
        : '已关闭，本地调用不可用';
  }

  Future<void> _toggleGateway(bool value, XboardState state) async {
    if (!value) {
      await _gateway.stopGateway();
      dialogs.showBanner(localizeZh('token 网关已关闭，本地调用不可用'));
      return;
    }
    if (_gateway.selectedModelId == null) {
      dialogs.showBanner(
        localizeZh('先选一个模型，再启动 token 网关'),
        level: BannerLevel.warning,
      );
      return;
    }
    if (!state.authed) {
      dialogs.showBanner(
        localizeZh('先登录，再启动 token 网关'),
        level: BannerLevel.warning,
      );
      return;
    }
    final balance = state.balanceCents;
    if (balance != null && balance <= 0 && !_gateway.selectedIsFree) {
      dialogs.showBanner(
        localizeZh('余额不足，先充值再启动 token 网关；选免费模型不受影响'),
        level: BannerLevel.warning,
      );
      return;
    }
    await ensureCloudKey(ref).catchError((Object _) => '');
    final ok = await _gateway.startGateway(userInitiated: true);
    if (!ok && mounted) {
      dialogs.showBanner(
        _gateway.gatewayError ?? localizeZh('网关启动失败'),
        level: BannerLevel.warning,
      );
    }
  }

  Widget _statusSection(BuildContext context, XboardState state) {
    final selected = _gateway.selectedModelName;
    return _titledSection(context, 'Token 网关', [
      DecorationListItem(
        leading: GlyphIcon(
          _gateway.running ? AppGlyphs.check : AppGlyphs.wifiOff,
        ),
        title: Text(localizeZh('启动token网关')),
        subtitle: Text(localizeZh(_gatewaySubtitle())),
        trailing: Switch(
          value: _gateway.gatewayEnabled || _gateway.running,
          onChanged: (value) => unawaited(_toggleGateway(value, state)),
        ),
      ),
      if (_gateway.isIos)
        DecorationListItem(
          leading: const GlyphIcon(AppGlyphs.info),
          title: Text(
            localizeZh(
              _gateway.iosLocalUsable ? 'iOS 本地网关地址' : 'iOS 云端地址一键配置',
            ),
          ),
          subtitle: Text(
            localizeZh(
              _gateway.iosLocalUsable
                  ? '其他软件填 $tokenGatewayLocalBaseUrl 即可调用，计费走余额'
                  : '本地网关未运行或内存峰值超限，已降级云端地址；复制地址+密钥+模型到其他软件，计费口径不变',
            ),
          ),
          trailing: Text(localizeZh('复制')),
          onPressed: () => unawaited(_copyCloudConfig()),
        ),
      DecorationListItem(
        leading: const GlyphIcon(AppGlyphs.sparkle),
        title: Text(localizeZh('已选模型')),
        subtitle: Text(localizeZh(selected.isEmpty ? '未选' : selected)),
        trailing: selected.isEmpty ? null : Text(localizeZh('配置软件')),
        onPressed: selected.isEmpty
            ? null
            : () {
                final model = _gateway.selectedModel;
                if (model != null) {
                  unawaited(
                    BaseNavigator.push(
                      context,
                      SoftwareConfigPage(
                        model: model,
                        category: _gateway.selectedCategory,
                      ),
                    ),
                  );
                }
              },
      ),
      if (!_gateway.isIos) ...[
        DecorationListItem(
          title: Text(localizeZh('局域网共享')),
          subtitle: Text(localizeZh('默认关；开启后同局域网设备可用本地密钥访问，请勿泄露密钥')),
          trailing: Switch(
            value: _gateway.lanSharing,
            onChanged: (value) async {
              if (value) {
                final confirmed = await dialogs.showMessage(
                  title: localizeZh('开启局域网共享？'),
                  message: TextSpan(
                    text: localizeZh(
                      '网关将绑定 0.0.0.0:$tokenGatewayPort，'
                      '同局域网设备凭本地虚拟密钥即可消耗你的余额。',
                    ),
                  ),
                );
                if (confirmed != true) return;
              }
              await _gateway.setLanSharing(value);
            },
          ),
        ),
        DecorationListItem(
          title: Text(localizeZh('强制选定模型')),
          subtitle: Text(localizeZh('默认关：软件请求具体模型时尊重请求；开启后一律映射已选模型')),
          trailing: Switch(
            value: _gateway.forceSelectedModel,
            onChanged: (value) =>
                unawaited(_gateway.setForceSelectedModel(value)),
          ),
        ),
        DecorationListItem(
          title: Text(localizeZh('本地地址与通用密钥')),
          subtitle: Text(
            '$tokenGatewayLocalBaseUrl\n'
            '${_gateway.ensureLocalKey('general')}',
          ),
          trailing: Text(localizeZh('复制')),
          onPressed: () => unawaited(
            dialogs.copy(
              'Base URL: $tokenGatewayLocalBaseUrl\n'
              'API Key: ${_gateway.ensureLocalKey('general')}\n'
              'Model: $tokenGatewayVirtualModel',
            ),
          ),
        ),
      ],
    ]);
  }

  Future<void> _copyCloudConfig() async {
    final key = await ensureCloudKey(ref).catchError((Object _) => '');
    await dialogs.copy(
      'Base URL: ${_gateway.iosLocalUsable ? tokenGatewayLocalBaseUrl : tokenGatewayCloudBaseUrl}\n'
      'API Key: ${_gateway.iosLocalUsable ? _gateway.ensureLocalKey('general') : key}\n'
      'Model: ${_gateway.selectedModelId ?? tokenGatewayVirtualModel}',
    );
  }

  Widget _categorySection(
    BuildContext context,
    String key,
    String title,
    List<GatewayModel> models,
  ) {
    final expanded = _expanded.contains(key);
    // 完善方案3第4项：每类默认展示3个，更多展开20个口径不变.
    final shown = expanded ? models : models.take(3).toList();
    return _titledSection(context, title, [
      if (models.isEmpty) DecorationListItem(title: Text(localizeZh('后台名单为空'))),
      for (final model in shown)
        DecorationListItem(
          leading: GlyphIcon(
            _gateway.selectedModelId == model.id
                ? AppGlyphs.check
                : AppGlyphs.sparkle,
          ),
          title: Text(model.name),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onPressed: model.available
              ? () => unawaited(_pickModel(model, key))
              : () => dialogs.showBanner(
                  localizeZh('${model.name} 当前暂不可用，请选其他模型'),
                  level: BannerLevel.warning,
                ),
        ),
      if (models.length > 3)
        DecorationListItem(
          title: Text(localizeZh(expanded ? '收起' : '更多（共 ${models.length} 个）')),
          onPressed: () => setState(() {
            expanded ? _expanded.remove(key) : _expanded.add(key);
          }),
        ),
    ]);
  }
}

class SoftwareConfigPage extends ConsumerStatefulWidget {
  const SoftwareConfigPage({
    super.key,
    required this.model,
    required this.category,
  });

  final GatewayModel model;
  final String category;

  @override
  ConsumerState<SoftwareConfigPage> createState() => _SoftwareConfigPageState();
}

class _SoftwareConfigPageState extends ConsumerState<SoftwareConfigPage> {
  final _detected = <String, bool>{};
  var _busy = '';

  @override
  void initState() {
    super.initState();
    _gateway.addListener(_onChanged);
    unawaited(_detect());
  }

  @override
  void dispose() {
    _gateway.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _detect() async {
    for (final software in tokenGatewaySoftware) {
      _detected[software.id] = await detectSoftware(software);
    }
    if (mounted) setState(() {});
  }

  bool _visible(SoftwareEntry software) {
    if (_gateway.isIos || _gateway.isAndroid) {
      return !software.desktopOnly;
    }
    return true;
  }

  String _statusOf(SoftwareEntry software) {
    final record = _gateway.configured[software.id];
    if (record == null) return '未配置';
    if (software.writesRealModel && record.modelId != widget.model.id) {
      return '需更新（模型已变更）';
    }
    return '已配置';
  }

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<SoftwareEntry>>{};
    for (final software in tokenGatewaySoftware.where(_visible)) {
      groups.putIfAbsent(software.group, () => []).add(software);
    }
    // 完善方案3第4项：配置页标题与注释缩小1号（软件名/按钮随档）.
    return scaledText(
      context,
      textScaleMinus1,
      Scaffold(
        title: localizeZh('常用软件配置'),
        body: ListView(
          padding: context.listInsets.page().copyWith(
            top: context.sectionsTopPadding,
            bottom: 20 + context.bottomInset,
          ),
          children: [
            generateSection(
              items: [
                DecorationListItem(
                  leading: const GlyphIcon(AppGlyphs.sparkle),
                  title: Text(widget.model.name),
                  subtitle: Text(
                    localizeZh(
                      '${switch (widget.category) {
                        'top' => '顶级大模型',
                        'value' => '性价比大模型',
                        'free' => '免费大模型',
                        'image' => '图像大模型',
                        'video' => '视频大模型',
                        _ => '已选模型',
                      }}'
                      ' · ${_gateway.isIos && !_gateway.iosLocalUsable ? tokenGatewayCloudBaseUrl : tokenGatewayLocalBaseUrl}'
                      '${_gateway.isIos && !_gateway.iosLocalUsable ? ' · iOS 云端配置（已降级）' : ''}',
                    ),
                  ),
                ),
              ],
            ),
            for (final entry in groups.entries)
              generateSection(
                title: localizeZh(entry.key),
                items: [
                  for (final software in entry.value) ...[
                    _softwareRow(context, software),
                    if (_gateway.configured.containsKey(software.id))
                      DecorationListItem(
                        title: Text(localizeZh('撤销 ${software.name} 配置')),
                        subtitle: Text(localizeZh('恢复备份并吊销独立本地密钥')),
                        onPressed: () => unawaited(undoSoftware(software)),
                      ),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _softwareRow(BuildContext context, SoftwareEntry software) {
    final detected = _detected[software.id];
    final status = _statusOf(software);
    final configured = _gateway.configured.containsKey(software.id);
    return DecorationListItem(
      leading: const GlyphIcon(AppGlyphs.grid),
      title: Text(software.name),
      subtitle: Text(
        localizeZh(
          '${software.levelLabel} · ${software.modelNameLabel}\n'
          '${_gateway.isIos || _gateway.isAndroid
              ? '手机端复制粘贴'
              : detected == null
              ? '检测中…'
              : detected
              ? '已检测到'
              : '未检测到'}'
          ' · $status',
        ),
      ),
      trailing: Text(
        localizeZh(
          _busy == software.id
              ? '处理中…'
              : _undetectedAuto(software)
              ? '未检测到·官网'
              : configured
              ? '重新配置'
              : '一键配置',
        ),
      ),
      onPressed: _busy.isNotEmpty
          ? null
          : _undetectedAuto(software)
          ? () => unawaited(launchUrl(Uri.parse(software.homepage)))
          : () => unawaited(_configure(context, software)),
    );
  }

  bool _undetectedAuto(SoftwareEntry software) =>
      software.level == SoftwareLevel.auto &&
      !_gateway.isIos &&
      !_gateway.isAndroid &&
      _detected[software.id] == false;

  Future<void> _configure(BuildContext context, SoftwareEntry software) async {
    setState(() => _busy = software.id);
    try {
      await ensureCloudKey(ref).catchError((Object _) => '');
      final localKey = _gateway.ensureLocalKey(software.id);
      final useCloud = _gateway.isIos && !_gateway.iosLocalUsable;
      final baseUrl = useCloud
          ? tokenGatewayCloudBaseUrl
          : tokenGatewayLocalBaseUrl;
      final apiKey = useCloud ? _gateway.cloudKey : localKey;
      if (software.level == SoftwareLevel.auto &&
          !_gateway.isIos &&
          !_gateway.isAndroid) {
        await _configureAuto(context, software, localKey);
      } else {
        await _configureGuided(context, software, baseUrl, apiKey);
      }
    } catch (error) {
      dialogs.showBanner(localizeZh('配置失败：$error'), level: BannerLevel.warning);
    } finally {
      if (mounted) setState(() => _busy = '');
    }
  }

  Future<void> _configureAuto(
    BuildContext context,
    SoftwareEntry software,
    String localKey,
  ) async {
    if (software.id == 'cherry-studio') {
      final link = cherryStudioDeepLink(
        baseUrl: tokenGatewayLocalBaseUrl,
        apiKey: localKey,
        model: widget.model.id,
      );
      final confirmed = await dialogs.showMessage(
        title: localizeZh('一键配置 Cherry Studio（真自动·深链导入）'),
        message: TextSpan(
          text: localizeZh(
            '将拉起 Cherry Studio 并预填 OpenHubs provider'
            '（$tokenGatewayLocalBaseUrl、独立本地密钥、'
            '$tokenGatewayVirtualModel），请在 Cherry Studio 内确认添加。',
          ),
        ),
      );
      if (confirmed != true) return;
      final launched = await launchUrl(Uri.parse(link));
      if (!launched) {
        await dialogs.copy(
          guidedConfigText(
            software,
            baseUrl: tokenGatewayLocalBaseUrl,
            apiKey: localKey,
            model: widget.model.id,
          ),
        );
        dialogs.showBanner(
          localizeZh('未拉起 Cherry Studio，配置已复制，请手动添加 provider'),
          level: BannerLevel.warning,
        );
        return;
      }
      await _markAndVerify(software, backupPath: '');
      return;
    }
    final ConfigPlan? plan = await buildConfigPlan(
      software,
      apiKey: localKey,
      model: widget.model.id,
    );
    if (plan == null) {
      await _configureGuided(
        context,
        software,
        tokenGatewayLocalBaseUrl,
        localKey,
      );
      return;
    }
    final confirmed = await dialogs.showMessage(
      title: localizeZh('一键配置 ${software.name}（真自动）'),
      message: TextSpan(
        text: localizeZh(
          '将合并写入：${plan.target}\n'
          '只改 OpenHubs 相关键，写入前自动备份 .bak，可撤销。\n\n${plan.diff}',
        ),
      ),
    );
    if (confirmed != true) return;
    final backupPath = await plan.apply();
    await _markAndVerify(software, backupPath: backupPath);
  }

  Future<void> _markAndVerify(
    SoftwareEntry software, {
    required String backupPath,
  }) async {
    await _gateway.markConfigured(
      ConfiguredSoftware(
        softwareId: software.id,
        modelId: widget.model.id,
        backupPath: backupPath,
        configuredAt: DateTime.now().toIso8601String(),
      ),
    );
    final result = await _gateway.verifyLocalGateway(software.id);
    dialogs.showBanner(
      localizeZh(
        result.ok
            ? '${software.name} 已配置：${result.message}'
            : '${software.name} 已写入配置，但${result.message}'
                  '${widget.category == 'free' ? '（免费模型可能限流，可回调用AI页改选性价比模型）' : ''}',
      ),
      level: result.ok ? BannerLevel.info : BannerLevel.warning,
    );
  }

  Future<void> _configureGuided(
    BuildContext context,
    SoftwareEntry software,
    String baseUrl,
    String apiKey,
  ) async {
    final text = guidedConfigText(
      software,
      baseUrl: baseUrl,
      apiKey: apiKey,
      model: widget.model.id,
    );
    final confirmed = await dialogs.showMessage(
      title: localizeZh('一键配置 ${software.name}（${software.levelLabel}）'),
      message: TextSpan(
        text: localizeZh(
          '${software.guide.isEmpty ? '在软件设置中填入以下三项。' : software.guide}'
          '\n\n$text\n\n点确认复制以上配置，粘贴完成后回来点验证。',
        ),
      ),
    );
    if (confirmed != true) return;
    await dialogs.copy(text);
    if (!mounted) return;
    final verify = await dialogs.showMessage(
      title: localizeZh('已复制，粘贴完成了吗？'),
      message: TextSpan(
        text: localizeZh(
          _gateway.isIos
              ? 'iOS 云端配置请在 ${software.name} 内发一条消息验证；确认后标记已配置。'
              : '点确认经本地网关发一条最小测试请求验证通路。',
        ),
      ),
    );
    if (verify != true) return;
    await _gateway.markConfigured(
      ConfiguredSoftware(
        softwareId: software.id,
        modelId: widget.model.id,
        configuredAt: DateTime.now().toIso8601String(),
      ),
    );
    if (_gateway.isIos && !_gateway.iosLocalUsable) {
      dialogs.showBanner(localizeZh('${software.name} 已标记配置（云端地址）'));
      return;
    }
    final result = await _gateway.verifyLocalGateway(software.id);
    dialogs.showBanner(
      localizeZh(
        result.ok
            ? '${software.name} 已配置：${result.message}'
            : '${software.name} ${result.message}',
      ),
      level: result.ok ? BannerLevel.info : BannerLevel.warning,
    );
  }

  Future<void> undoSoftware(SoftwareEntry software) async {
    final record = _gateway.configured[software.id];
    if (record == null) return;
    final confirmed = await dialogs.showMessage(
      title: localizeZh('撤销 ${software.name} 配置？'),
      message: TextSpan(text: localizeZh('恢复备份配置并吊销该软件独立本地密钥。')),
    );
    if (confirmed != true) return;
    await undoConfig(
      software,
      backupPath: record.backupPath,
      apiKey: _gateway.localKeys[software.id] ?? '',
      model: record.modelId,
    );
    await _gateway.revokeLocalKey(software.id);
    await _gateway.unmarkConfigured(software.id);
    dialogs.showBanner(localizeZh('${software.name} 已撤销配置'));
  }
}
