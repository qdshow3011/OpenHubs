import 'package:flutter_test/flutter_test.dart';
import 'package:shtong/features/xboard/ai_app_install.dart';
import 'package:shtong/features/xboard/ai_internal_apps.dart';
import 'package:shtong/features/xboard/models.dart';

void main() {
  group('方案2第6项 应用仓库化', () {
    test('admin-added chat program syncs name/注释 into the shelf', () {
      final apps = aiMergeInternalApps(const [
        XboardAiInternalApp(
          key: 'poem',
          name: '写诗助手',
          description: '给个主题，写一首诗',
          sort: 90,
          programType: 'chat',
          isBuiltin: false,
          programWelcome: '想写什么主题？',
        ),
      ]);
      final poem = apps.firstWhere((app) => app.key == 'poem');
      expect(poem.name, '写诗助手');
      expect(poem.description, '给个主题，写一首诗');
      expect(poem.isGenericChat, isTrue);
      expect(poem.programWelcome, '想写什么主题？');
      expect(apps.length, 15);
    });

    test('disabled admin app and stray entries stay off the shelf', () {
      final apps = aiMergeInternalApps(const [
        XboardAiInternalApp(
          key: 'poem',
          name: '写诗助手',
          enabled: false,
          programType: 'chat',
          isBuiltin: false,
        ),
        XboardAiInternalApp(key: 'external', name: '外部应用'),
        XboardAiInternalApp(
          key: 'search',
          name: '联网搜索',
          programType: 'chat',
          isBuiltin: false,
        ),
      ]);
      expect(apps.map((app) => app.key), aiInternalAppKeys);
    });

    test('registry payload parses program fields', () {
      final app = XboardAiInternalApp.fromJson(const {
        'key': 'poem',
        'name': '写诗助手',
        'description': '注释',
        'program_type': 'chat',
        'is_builtin': false,
        'program': {'welcome': '你好', 'entry': ''},
      });
      expect(app.isGenericChat, isTrue);
      expect(app.isBuiltin, isFalse);
      expect(app.programWelcome, '你好');
    });

    test('install defaults: built-ins installed, new apps not', () {
      final installed = AiAppInstallStore.resolveInstalled(null);
      for (final key in aiInternalAppKeys) {
        expect(AiAppInstallStore.isInstalled(installed, key), isTrue);
      }
      expect(AiAppInstallStore.isInstalled(installed, 'poem'), isFalse);
      // Once recorded, the record is the whole truth (uninstall sticks).
      final recorded = AiAppInstallStore.resolveInstalled({'poem'});
      expect(AiAppInstallStore.isInstalled(recorded, 'image'), isFalse);
      expect(AiAppInstallStore.isInstalled(recorded, 'poem'), isTrue);
    });
  });
}
