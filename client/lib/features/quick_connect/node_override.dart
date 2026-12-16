import 'dart:convert';

/// Local edits of subscription nodes （方案八第7项）: field overrides keyed
/// by node name, stored outside the profile file so a subscription
/// update never overwrites them. The overlay carries them to the Core
/// under [nodeOverridesOverlayKey]; the Core merge applies them onto the
/// profile's proxies by name and drops the key, so the running config
/// never sees it.
const nodeOverridesOverlayKey = 'x-node-overrides';

/// The remark lives only in the override; it is never a Core field.
const nodeRemarkKey = 'x-remark';

typedef NodeOverrides = Map<String, Map<String, Object?>>;

String encodeNodeOverrides(NodeOverrides overrides) => jsonEncode(overrides);

NodeOverrides decodeNodeOverrides(String? encoded) {
  if (encoded == null || encoded.isEmpty) return {};
  Object? raw;
  try {
    raw = jsonDecode(encoded);
  } catch (_) {
    return {};
  }
  if (raw is! Map) return {};
  final result = <String, Map<String, Object?>>{};
  for (final entry in raw.entries) {
    final value = entry.value;
    if (value is! Map) continue;
    result[entry.key.toString()] = {
      for (final field in value.entries) field.key.toString(): field.value,
    };
  }
  return result;
}

/// The override as the Core overlay carries it: remark stripped, empty
/// nodes dropped. Null when nothing is overridden, so the overlay of an
/// unedited install stays byte-identical to before.
Map<String, Map<String, Object?>>? nodeOverridesForOverlay(
  NodeOverrides overrides,
) {
  final result = <String, Map<String, Object?>>{};
  for (final entry in overrides.entries) {
    final fields = {
      for (final field in entry.value.entries)
        if (field.key != nodeRemarkKey && field.value != null)
          field.key: field.value,
    };
    if (fields.isNotEmpty) result[entry.key] = fields;
  }
  return result.isEmpty ? null : result;
}

/// Applies [overrides] onto a proxies list in place (the non-overlay
/// config path, where Dart holds the whole config). A field set to null
/// removes the key; the remark never lands on a proxy.
void applyNodeOverridesToProxies(
  List<dynamic> proxies,
  NodeOverrides overrides,
) {
  if (overrides.isEmpty) return;
  for (final proxy in proxies) {
    if (proxy is! Map) continue;
    final fields = overrides[proxy['name']?.toString()];
    if (fields == null) continue;
    for (final field in fields.entries) {
      if (field.key == nodeRemarkKey) continue;
      if (field.value == null) {
        proxy.remove(field.key);
      } else if (field.value is Map && proxy[field.key] is Map) {
        // Nested options (smux) merge, so toggling one key keeps the
        // subscription's other options under it.
        proxy[field.key] = {
          ...(proxy[field.key] as Map),
          ...(field.value as Map),
        };
      } else {
        proxy[field.key] = field.value;
      }
    }
  }
}

/// The editable fields of one node, Shadowrocket order （方案八第7项）.
/// [definition] is the subscription definition already merged with any
/// local override; absent fields read as empty/off.
class NodeEditFields {
  const NodeEditFields({
    this.type = '',
    this.server = '',
    this.port = '',
    this.password = '',
    this.passwordKey = 'password',
    this.network = '',
    this.flow = '',
    this.tls = false,
    this.mux = false,
    this.plugin = '',
    this.tcpFastOpen = false,
    this.udp = false,
    this.dialerProxy = '',
    this.remark = '',
  });

  factory NodeEditFields.fromDefinition(Map<String, Object?> definition) {
    String text(String key) => definition[key]?.toString() ?? '';
    final smux = definition['smux'];
    return NodeEditFields(
      type: text('type'),
      server: text('server'),
      port: text('port'),
      password: definition['password']?.toString() ?? text('uuid'),
      passwordKey: definition.containsKey('password') ? 'password' : 'uuid',
      network: text('network'),
      flow: text('flow'),
      tls: definition['tls'] == true,
      mux: smux is Map && smux['enabled'] == true,
      plugin: text('plugin'),
      tcpFastOpen: definition['tfo'] == true,
      udp: definition['udp'] == true,
      dialerProxy: text('dialer-proxy'),
      remark: text(nodeRemarkKey),
    );
  }

  final String type;
  final String server;
  final String port;
  final String password;
  final String passwordKey;
  final String network;
  final String flow;
  final bool tls;
  final bool mux;
  final String plugin;
  final bool tcpFastOpen;
  final bool udp;
  final String dialerProxy;
  final String remark;

  /// The override map this edit saves. Empty text removes the field
  /// from the node (null), except type/server/port/password which the
  /// caller validates non-empty before saving.
  Map<String, Object?> toOverride() {
    Object? textOrNull(String value) =>
        value.trim().isEmpty ? null : value.trim();
    return {
      'type': type.trim(),
      'server': server.trim(),
      'port': int.tryParse(port.trim()) ?? port.trim(),
      passwordKey: password,
      'network': textOrNull(network),
      'flow': textOrNull(flow),
      'tls': tls,
      'smux': {'enabled': mux},
      'plugin': textOrNull(plugin),
      'tfo': tcpFastOpen,
      'udp': udp,
      'dialer-proxy': textOrNull(dialerProxy),
      nodeRemarkKey: textOrNull(remark),
    };
  }
}

/// First validation issue key, or null. Keys map to localized text in
/// the view; logic stays locale-free.
String? nodeEditIssue(NodeEditFields fields) {
  if (fields.type.trim().isEmpty) return 'type';
  if (fields.server.trim().isEmpty) return 'server';
  final port = int.tryParse(fields.port.trim());
  if (port == null || port < 1 || port > 65535) return 'port';
  if (fields.password.isEmpty) return 'password';
  return null;
}
