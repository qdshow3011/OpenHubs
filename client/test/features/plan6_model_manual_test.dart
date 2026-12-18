import 'package:shtong/features/xboard/ai_chat_store.dart';
import 'package:shtong/features/xboard/ai_common.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:flutter_test/flutter_test.dart';

// Plan6 item 6: no automatic (scene/task) model selection. Manual
// picks are kept; the default is the cheapest featured model until
// picked by hand; legacy automatic sessions migrate to a concrete
// model instead of staying model-less.
void main() {
  XboardAiModel model(String id, {double? input, double? output}) =>
      XboardAiModel(
        id: id,
        name: id,
        intelligenceIndex: 50,
        openSource: false,
        promptPriceCnyPer1m: input,
        completionPriceCnyPer1m: output,
      );

  final overview = XboardAiOverview(
    models: [
      model('pricey', input: 10, output: 30),
      model('cheap', input: 1, output: 2),
      model('mid', input: 3, output: 4),
    ],
  );

  group('plan6 default model resolution', () {
    test('no stored pick defaults to the cheapest featured model', () {
      expect(aiManualOrCheapestModel(overview)?.id, 'cheap');
    });

    test('a stored automatic default still resolves to cheapest', () {
      expect(
        aiManualOrCheapestModel(
          overview,
          storedDefaultId: 'mid',
          storedManual: false,
        )?.id,
        'cheap',
      );
    });

    test('a hand-picked default is kept, not overridden', () {
      expect(
        aiManualOrCheapestModel(
          overview,
          storedDefaultId: 'pricey',
          storedManual: true,
        )?.id,
        'pricey',
      );
    });

    test('a hand-picked default that left the catalog falls back', () {
      expect(
        aiManualOrCheapestModel(
          overview,
          storedDefaultId: 'gone',
          storedManual: true,
        )?.id,
        'cheap',
      );
    });

    test('empty catalog resolves to null, never throws', () {
      expect(aiManualOrCheapestModel(const XboardAiOverview()), isNull);
    });
  });

  group('plan6 legacy automatic session migration', () {
    AiChatSession session(String id, String? modelId) =>
        AiChatSession(id: id, updatedAt: 1, modelId: modelId);

    test('automatic sessions pin to the default, manual ones keep', () {
      final migrated = aiChatMigrateAutoSessions([
        session('a', null),
        session('b', 'pricey'),
        session('c', ''),
      ], 'cheap');
      expect(migrated.map((s) => s.modelId), ['cheap', 'pricey', 'cheap']);
    });

    test('without a fallback the list is unchanged for a later retry', () {
      final sessions = [session('a', null)];
      expect(aiChatMigrateAutoSessions(sessions, null), same(sessions));
      expect(aiChatMigrateAutoSessions(sessions, ''), same(sessions));
    });

    test('migration is idempotent', () {
      final once = aiChatMigrateAutoSessions([session('a', null)], 'cheap');
      final twice = aiChatMigrateAutoSessions(once, 'mid');
      expect(twice.single.modelId, 'cheap');
    });
  });
}
