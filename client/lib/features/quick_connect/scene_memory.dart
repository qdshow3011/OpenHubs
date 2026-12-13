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

/// Every scene's memory, keyed by canonical scene. A removed legacy
/// scene's memory is dropped on decode instead of migrating, so it
/// cannot resurface under its successor.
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
      if (key == 'work' || key == 'social') continue;
      final scenario = OverseasScenarioInfo.fromStorageKey(key);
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
