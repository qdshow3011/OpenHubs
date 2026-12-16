import 'package:shtong/features/quick_connect/logic.dart';
import 'package:shtong/features/quick_connect/scenario.dart';
import 'package:shtong/features/quick_connect/scene_verify.dart';
import 'package:flutter_test/flutter_test.dart';

CatalogNode _node(String name) {
  return CatalogNode(name: name, groupName: 'BestHubs');
}

void main() {
  group('sceneProbeUrl', () {
    test('each scene probes the domain its traffic goes to', () {
      expect(
        sceneProbeUrl(OverseasScenario.ai, AiApp.chatgpt),
        'https://chatgpt.com',
      );
      expect(
        sceneProbeUrl(OverseasScenario.ai, AiApp.claude),
        'https://claude.ai',
      );
      expect(
        sceneProbeUrl(OverseasScenario.ai, AiApp.muse),
        'https://www.meta.ai',
      );
      expect(
        sceneProbeUrl(OverseasScenario.ai, AiApp.gemini),
        'https://gemini.google.com',
      );
      expect(
        sceneProbeUrl(OverseasScenario.ai, AiApp.general),
        'https://openrouter.ai',
      );
      expect(
        sceneProbeUrl(OverseasScenario.streaming, AiApp.general),
        'https://www.youtube.com',
      );
      // Legacy social collapses onto smart (scheme 4 item 2).
      expect(
        sceneProbeUrl(OverseasScenario.social, AiApp.general),
        'https://www.google.com',
      );
      expect(
        sceneProbeUrl(OverseasScenario.smart, AiApp.general),
        'https://www.google.com',
      );
      expect(
        sceneProbeUrl(OverseasScenario.global, AiApp.general),
        'https://www.google.com',
      );
      expect(
        sceneProbeUrl(OverseasScenario.general, AiApp.general),
        'https://www.google.com',
      );
    });
  });

  group('verifySceneNodes', () {
    test('first answering candidate wins; failures are recorded', () async {
      final calls = <String>[];
      final result = await verifySceneNodes(
        candidates: [_node('日本 01'), _node('美国 01'), _node('新加坡 01')],
        probeUrl: 'https://chatgpt.com',
        probe: (node, url) async {
          calls.add(node.name);
          if (node.name == '日本 01') return null;
          return 42;
        },
      );
      expect(result.passed, isTrue);
      expect(result.node?.name, '美国 01');
      expect(result.delayMs, 42);
      expect(result.verifiedAt, isNotNull);
      expect(calls, ['日本 01', '美国 01']);
      expect(
        [for (final attempt in result.tried) attempt.nodeName],
        ['日本 01', '美国 01'],
      );
      expect(result.tried.first.passed, isFalse);
      expect(result.tried.last.passed, isTrue);
    });

    test('all failing returns null and lists every tried node', () async {
      final result = await verifySceneNodes(
        candidates: [_node('日本 01'), _node('美国 01')],
        probeUrl: 'https://chatgpt.com',
        probe: (node, url) async => null,
      );
      expect(result.passed, isFalse);
      expect(result.node, isNull);
      expect(result.verifiedAt, isNull);
      expect(result.tried.length, 2);
    });

    test('probe exceptions count as failures, not crashes', () async {
      final result = await verifySceneNodes(
        candidates: [_node('日本 01'), _node('美国 01')],
        probeUrl: 'https://chatgpt.com',
        probe: (node, url) async {
          if (node.name == '日本 01') throw StateError('core down');
          return 30;
        },
      );
      expect(result.node?.name, '美国 01');
    });

    test('a hanging probe is capped per candidate and by budget', () async {
      final watch = Stopwatch()..start();
      final result = await verifySceneNodes(
        candidates: [_node('A'), _node('B'), _node('C')],
        probeUrl: 'https://chatgpt.com',
        probe: (node, url) =>
            Future.delayed(const Duration(seconds: 30), () => 10),
        totalBudget: const Duration(milliseconds: 250),
        perCandidateTimeout: const Duration(milliseconds: 100),
      );
      watch.stop();
      expect(result.passed, isFalse);
      expect(result.tried.length, lessThanOrEqualTo(3));
      expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
    });

    test('at most five candidates are tried', () async {
      var calls = 0;
      final result = await verifySceneNodes(
        candidates: [
          _node('A'),
          _node('B'),
          _node('C'),
          _node('D'),
          _node('E'),
          _node('F'),
          _node('G'),
        ],
        probeUrl: 'https://chatgpt.com',
        probe: (node, url) async {
          calls++;
          return null;
        },
      );
      expect(calls, 5);
      expect(result.tried.length, 5);
    });
  });

  group('SceneVerifyState', () {
    test('recent failures demote; a later pass clears the demotion', () {
      final now = DateTime(2026, 12, 12, 9, 0);
      final failed = SceneVerifyState(
        failedAt: {'日本 01': now.subtract(const Duration(minutes: 2))},
      );
      expect(failed.demotedNames(now: now), {'日本 01'});
      final stale = SceneVerifyState(
        failedAt: {'日本 01': now.subtract(const Duration(minutes: 11))},
      );
      expect(stale.demotedNames(now: now), isEmpty);
      final recovered = SceneVerifyState(
        failedAt: {'日本 01': now.subtract(const Duration(minutes: 5))},
        verifiedAt: {'日本 01': now.subtract(const Duration(minutes: 1))},
      );
      expect(recovered.demotedNames(now: now), isEmpty);
      expect(recovered.verifiedAtFor('日本 01'), isNotNull);
      expect(recovered.verifiedAtFor('美国 01'), isNull);
    });

    test('verification expires after thirty minutes', () {
      final at = DateTime(2026, 12, 12, 9);
      expect(
        sceneVerificationExpired(at, now: at.add(Duration(minutes: 29))),
        isFalse,
      );
      expect(
        sceneVerificationExpired(at, now: at.add(Duration(minutes: 31))),
        isTrue,
      );
    });

    test('showHourMinute renders local HH:MM', () {
      final time = DateTime(2026, 12, 12, 9, 7, 30);
      expect(showHourMinute(time), '09:07');
    });
  });
}
