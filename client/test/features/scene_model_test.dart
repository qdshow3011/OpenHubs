import 'package:shtong/features/xboard/models.dart';
import 'package:flutter_test/flutter_test.dart';

// Plan6 item 6 removed scene/task automatic model selection; the
// panel's scene_models mapping is still parsed (and ignored) so an
// older panel payload can never break overview loading.
void main() {
  group('XboardAiOverview scene_models parsing', () {
    test('parses the panel mapping and drops non-string entries', () {
      final overview = XboardAiOverview.fromJson({
        'scene_models': {
          'ai.chatgpt': ['openai/gpt-6.2-sol'],
          'task.coding': ['besthubs/coding', 42],
          'bogus': 'not-a-list',
        },
        'models': [],
      });
      expect(overview.sceneModels['ai.chatgpt'], ['openai/gpt-6.2-sol']);
      expect(overview.sceneModels['task.coding'], ['besthubs/coding']);
      expect(overview.sceneModels.containsKey('bogus'), isFalse);
    });
  });
}
