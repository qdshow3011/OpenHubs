import 'dart:async';
import 'dart:io';

import 'package:shtong/common/common.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/form/form.dart';
import 'package:shtong/providers/providers.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'node_override.dart';
import 'state.dart';

/// 编辑节点 （方案八第7项， Shadowrocket式）: type, address, port,
/// password with show/hide, transport, flow, TLS, multiplexing, plugin,
/// TCP fast open, UDP forwarding, dialer proxy and remark, saved from
/// the top right. The edit is a local override kept outside the
/// subscription profile, so a subscription update never overwrites it;
/// the page says so, and a node already carrying one is marked.
class NodeEditView extends ConsumerStatefulWidget {
  const NodeEditView({super.key, required this.nodeName, this.nodeType = ''});

  final String nodeName;
  final String nodeType;

  @override
  ConsumerState<NodeEditView> createState() => _NodeEditViewState();
}

class _NodeEditViewState extends ConsumerState<NodeEditView> {
  final _type = TextEditingController();
  final _server = TextEditingController();
  final _port = TextEditingController();
  final _password = TextEditingController();
  final _network = TextEditingController();
  final _flow = TextEditingController();
  final _plugin = TextEditingController();
  final _dialerProxy = TextEditingController();
  final _remark = TextEditingController();
  var _passwordKey = 'password';
  var _tls = false;
  var _mux = false;
  var _tcpFastOpen = false;
  var _udp = false;
  var _loaded = false;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _type.dispose();
    _server.dispose();
    _port.dispose();
    _password.dispose();
    _network.dispose();
    _flow.dispose();
    _plugin.dispose();
    _dialerProxy.dispose();
    _remark.dispose();
    super.dispose();
  }

  /// The subscription definition merged with the local override, so the
  /// form shows exactly what the Core will run.
  Future<void> _load() async {
    final overrides = await ref
        .read(nodeOverridesProvider.notifier)
        .ensureLoaded();
    var definition = <String, Object?>{
      'name': widget.nodeName,
      'type': widget.nodeType,
    };
    final profile = ref.read(currentProfileProvider);
    if (profile != null && profile.type != ProfileType.custom) {
      try {
        final path = await appPath.getProfilePath(profile.id.toString());
        final decoded = loadPlainYaml(await File(path).readAsString());
        if (decoded is Map && decoded['proxies'] is List) {
          for (final proxy in decoded['proxies'] as List) {
            if (proxy is Map && proxy['name']?.toString() == widget.nodeName) {
              definition = {
                for (final entry in proxy.entries)
                  entry.key.toString(): entry.value,
              };
            }
          }
        }
      } catch (_) {
        // An unreadable profile still leaves the override editable.
      }
    }
    final override = overrides[widget.nodeName];
    if (override != null) {
      final merged = {...definition};
      applyNodeOverridesToProxies([merged], {widget.nodeName: override});
      definition = {...merged, nodeRemarkKey: override[nodeRemarkKey]};
    }
    if (!mounted) return;
    final fields = NodeEditFields.fromDefinition(definition);
    setState(() {
      _type.text = fields.type;
      _server.text = fields.server;
      _port.text = fields.port;
      _password.text = fields.password;
      _passwordKey = fields.passwordKey;
      _network.text = fields.network;
      _flow.text = fields.flow;
      _tls = fields.tls;
      _mux = fields.mux;
      _plugin.text = fields.plugin;
      _tcpFastOpen = fields.tcpFastOpen;
      _udp = fields.udp;
      _dialerProxy.text = fields.dialerProxy;
      _remark.text = fields.remark;
      _loaded = true;
    });
  }

  NodeEditFields _fields() => NodeEditFields(
    type: _type.text,
    server: _server.text,
    port: _port.text,
    password: _password.text,
    passwordKey: _passwordKey,
    network: _network.text,
    flow: _flow.text,
    tls: _tls,
    mux: _mux,
    plugin: _plugin.text,
    tcpFastOpen: _tcpFastOpen,
    udp: _udp,
    dialerProxy: _dialerProxy.text,
    remark: _remark.text,
  );

  Future<void> _save() async {
    if (_saving) return;
    final fields = _fields();
    final issue = nodeEditIssue(fields);
    if (issue != null) {
      dialogs.showBanner(
        localizeZh(switch (issue) {
          'type' => '类型不能为空',
          'server' => '地址不能为空',
          'port' => '端口须为 1–65535 的数字',
          _ => '密码不能为空',
        }),
        level: BannerLevel.warning,
      );
      return;
    }
    setState(() => _saving = true);
    ref
        .read(nodeOverridesProvider.notifier)
        .save(widget.nodeName, fields.toOverride());
    final running = ref.read(isStartProvider);
    final isCurrent = ref.read(focusedNodeProvider) == widget.nodeName;
    if (!running) {
      dialogs.showBanner(localizeZh('已保存，下次连接时生效'));
      if (mounted) Navigator.of(context).pop();
      return;
    }
    if (!isCurrent) {
      // Not the node carrying traffic: re-apply at once, no reconnect
      // prompt needed.
      unawaited(
        ref.read(setupActionProvider.notifier).applyProfile(force: true),
      );
      dialogs.showBanner(localizeZh('已保存并即时生效'));
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final reconnect = await dialogs.showMessage(
      title: localizeZh('编辑当前节点'),
      message: TextSpan(text: localizeZh('已保存。当前连接使用的是这个节点，重新连接后新配置生效。')),
      confirmText: localizeZh('立即重连'),
      cancelText: localizeZh('稍后'),
    );
    if (reconnect == true) {
      await ref.read(setupActionProvider.notifier).applyProfile(force: true);
      dialogs.showBanner(localizeZh('已按新配置重新连接'));
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _restoreSubscription() async {
    ref.read(nodeOverridesProvider.notifier).clear(widget.nodeName);
    if (ref.read(isStartProvider)) {
      unawaited(
        ref.read(setupActionProvider.notifier).applyProfile(force: true),
      );
    }
    dialogs.showBanner(localizeZh('已恢复订阅配置'));
    if (mounted) Navigator.of(context).pop();
  }

  Widget _textRow(
    String title,
    TextEditingController controller, {
    String? hint,
    TextInputType? keyboardType,
  }) {
    return FormRow(
      title: localizeZh(title),
      trailing: FormRowTextField(
        controller: controller,
        hintText: hint == null ? null : localizeZh(hint),
        keyboardType: keyboardType,
        autocorrect: false,
      ),
    );
  }

  Widget _toggleRow(String title, bool value, ValueChanged<bool> onChanged) {
    return ListItem.toggle(
      title: Text(localizeZh(title)),
      value: value,
      onChanged: (next) => setState(() => onChanged(next)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasOverride = ref.watch(
      nodeOverridesProvider.select(
        (state) => state.containsKey(widget.nodeName),
      ),
    );
    return Scaffold(
      title: localizeZh('编辑节点'),
      isLoading: !_loaded,
      actions: [
        GestureDetector(
          onTap: _loaded && !_saving ? () => unawaited(_save()) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              localizeZh('保存'),
              style: AppTextStyle.body
                  .of(context, emphasized: true)
                  .copyWith(color: context.colorScheme.primary),
            ),
          ),
        ),
      ],
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [
          generateSection(
            title: widget.nodeName,
            footer: localizeZh(
              hasOverride
                  ? '此节点已有本地编辑：保存在本机，订阅更新不会冲掉；恢复订阅配置可清除。'
                  : '订阅节点可编辑：修改保存在本机，订阅更新不会冲掉。',
            ),
            items: [
              _textRow('类型', _type, hint: '如 vless / trojan / ss'),
              _textRow('地址', _server),
              _textRow('端口', _port, keyboardType: TextInputType.number),
              FormRow(
                title: localizeZh('密码'),
                trailing: FormRowSecretTextField(controller: _password),
              ),
              _textRow('传输方式', _network, hint: 'tcp / ws / grpc'),
              _textRow('流控', _flow, hint: '如 xtls-rprx-vision'),
              _toggleRow('TLS', _tls, (value) => _tls = value),
              _toggleRow('多路复用', _mux, (value) => _mux = value),
              _textRow('插件', _plugin, hint: '如 obfs / v2ray-plugin'),
              _toggleRow('TCP 快速打开', _tcpFastOpen, (v) => _tcpFastOpen = v),
              _toggleRow('UDP 转发', _udp, (value) => _udp = value),
              _textRow('代理通过', _dialerProxy, hint: '前置代理节点名'),
              _textRow('备注', _remark),
            ],
          ),
          if (hasOverride)
            generateSection(
              items: [
                DecorationListItem(
                  leading: const GlyphIcon(AppGlyphs.refresh),
                  title: Text(localizeZh('恢复订阅配置')),
                  onPressed: () => unawaited(_restoreSubscription()),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
