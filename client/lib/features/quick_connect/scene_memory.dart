import 'dart:convert';

import 'scenario.dart';

/// One scene's remembered node: what was picked, whether the user picked
/// it by hand (auto pick then leaves it alone until 恢复自动）, and when
/// it last passed a live probe.
class SceneNodeMemory {
  const SceneNodeMemory({
    required this.nodeName,
    this.manual = false,
    this.verifiedAt,
  });

  final String nodeName;
  final bool manual;
  final DateTime? verifiedAt;

  SceneNodeMemory copyWith({
    String? nodeName,
    bool? manual,
    DateTime? verifiedAt,
  }) {
    return SceneNodeMemory(
      nodeName: nodeName ?? this.nodeName,
      manual: manual ?? this.manual,
      verifiedAt: verifiedAt ?? this.verifiedAt,
    );
  }
}

/// Every scene's memory, keyed by canonical scene, so 办公社交 keeps a
/// node of its own. A legacy 社交通讯 memory migrates onto 办公社交
/// unless that scene already has one of its own.
class SceneNodeMemories {
  const SceneNodeMemories([this.byScene = const {}]);

  final Map<OverseasScenario, SceneNodeMemory> byScene;

  SceneNodeMemory? of(OverseasScenario scenario) => byScene[scenario.canonical];

  SceneNodeMemories withMemory(
    OverseasScenario scenario,
    SceneNodeMemory? memory,
  ) {
    final next = {...byScene};
    if (memory == null) {
      next.remove(scenario.canonical);
    } else {
      next[scenario.canonical] = memory;
    }
    return SceneNodeMemories(next);
  }

  String encode() {
    return jsonEncode({
      for (final entry in byScene.entries)
        entry.key.canonical.name: {
          'node': entry.value.nodeName,
          'manual': entry.value.manual,
          'verifiedAt': entry.value.verifiedAt?.millisecondsSinceEpoch,
        },
    });
  }

  static SceneNodeMemories decode(String? encoded) {
    if (encoded == null || encoded.isEmpty) return const SceneNodeMemories();
    Object? raw;
    try {
      raw = jsonDecode(encoded);
    } catch (_) {
      return const SceneNodeMemories();
    }
    if (raw is! Map) return const SceneNodeMemories();
    final byScene = <OverseasScenario, SceneNodeMemory>{};
    for (final entry in raw.entries) {
      final value = entry.value;
      if (value is! Map) continue;
      final node = value['node'];
      if (node is! String || node.isEmpty) continue;
      final verified = value['verifiedAt'];
      final key = entry.key.toString();
      final scenario =
          OverseasScenario.values
              .where((value) => value.name == key)
              .firstOrNull
              ?.canonical ??
          OverseasScenarioInfo.fromStorageKey(key);
      if (key == 'social' && byScene.containsKey(scenario)) continue;
      byScene[scenario] = SceneNodeMemory(
        nodeName: node,
        manual: value['manual'] == true,
        verifiedAt: verified is int
            ? DateTime.fromMillisecondsSinceEpoch(verified)
            : null,
      );
    }
    return SceneNodeMemories(byScene);
  }
}
