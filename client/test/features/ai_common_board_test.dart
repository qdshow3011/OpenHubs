import 'package:shtong/common/app_localizations.dart';
import 'package:shtong/features/xboard/ai_common.dart';
import 'package:shtong/state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:flutter_test/flutter_test.dart';

XboardAiModel _model(
  String id,
  String name, {
  String provider = '',
  String company = '',
  bool featured = false,
  String tier = '',
  double? index,
  bool? open,
  int rank = 0,
}) => XboardAiModel(
  id: id,
  name: name,
  provider: provider,
  company: company,
  isFeatured: featured,
  priceTier: tier,
  intelligenceIndex: index,
  openSource: open,
  boardRank: rank,
);

void main() {
  group('aiFormatTokens', () {
    test('scales K/M and keeps small counts verbatim', () {
      expect(aiFormatTokens(512), '512');
      expect(aiFormatTokens(128000), '128K');
      expect(aiFormatTokens(1500), '1.5K');
      expect(aiFormatTokens(1048576), '1M');
      expect(aiFormatTokens(2500000), '2.5M');
    });
  });

  group('aiBalancedModel', () {
    test('prefers featured standard, then standard, then featured', () {
      final flagship = _model('a', 'A', featured: true, tier: 'flagship');
      final standard = _model('b', 'B', tier: 'standard');
      final featuredStandard = _model(
        'c',
        'C',
        featured: true,
        tier: 'standard',
      );
      expect(aiBalancedModel([flagship, standard, featuredStandard])?.id, 'c');
      expect(aiBalancedModel([flagship, standard])?.id, 'b');
      expect(aiBalancedModel([flagship])?.id, 'a');
      expect(aiBalancedModel(const []), isNull);
    });
  });

  group('aiTrialBoardOf', () {
    test('splits synced board into closed/open sorted by index', () {
      final overview = XboardAiOverview(
        models: [
          _model(
            'moonshotai/kimi-k3.1-pro',
            'Kimi K3.1 Pro',
            provider: 'moonshotai',
            index: 47,
            open: true,
            rank: 1,
          ),
          _model(
            'z-ai/glm-5.4',
            'GLM-5.4',
            provider: 'z-ai',
            index: 42,
            open: true,
            rank: 4,
          ),
          _model(
            'anthropic/claude-sonnet-5.5',
            'Claude Sonnet 5.5',
            provider: 'anthropic',
            index: 55,
            open: false,
            rank: 9,
          ),
          _model(
            'anthropic/claude-fable-5.2',
            'Claude Fable 5.2',
            provider: 'anthropic',
            index: 65,
            open: false,
            rank: 1,
          ),
          _model('vendor/off-board', 'Off Board', provider: 'vendor'),
        ],
      );
      final board = aiTrialBoardOf(overview);
      expect(board.open.map((r) => r.model.id), [
        'moonshotai/kimi-k3.1-pro',
        'z-ai/glm-5.4',
      ]);
      expect(board.closed.map((r) => r.model.id), [
        'anthropic/claude-fable-5.2',
        'anthropic/claude-sonnet-5.5',
      ]);
      // Default trial model is the balanced closed pick (Sonnet 5.5).
      expect(aiTrialDefaultModel(overview)?.id, 'anthropic/claude-sonnet-5.5');
    });

    test('snapshot matching fills board fields on older panels', () {
      final overview = XboardAiOverview(
        models: [
          _model(
            'moonshotai/kimi-k3.1-pro',
            'Kimi K3.1 Pro',
            provider: 'moonshotai',
          ),
          _model('openai/gpt-6.3-astra', 'GPT-6.3 Astra', provider: 'openai'),
        ],
      );
      final board = aiTrialBoardOf(overview);
      expect(board.open.single.model.id, 'moonshotai/kimi-k3.1-pro');
      expect(board.open.single.index, 47);
      expect(board.closed.single.index, 64);
    });

    test('empty board falls back to featured catalog as closed', () {
      final overview = XboardAiOverview(
        models: [
          _model('vendor/one', 'One', provider: 'vendor', company: 'Vendor'),
        ],
      );
      final board = aiTrialBoardOf(overview);
      expect(board.open, isEmpty);
      expect(board.closed.single.model.id, 'vendor/one');
      expect(board.closed.single.vendor, 'Vendor');
    });
  });

  group('aiFeaturedGroupsOf', () {
    test('groups catalog by provider when panel ships no groups', () {
      final overview = XboardAiOverview(
        models: [
          _model('a/1', 'A1', provider: 'a', company: 'A Co'),
          _model('a/2', 'A2', provider: 'a', company: 'A Co'),
          _model('b/1', 'B1', company: 'B Co'),
        ],
      );
      final groups = aiFeaturedGroupsOf(overview);
      expect(groups.length, 2);
      expect(groups.first.company, 'A Co');
      expect(groups.first.models.length, 2);
      expect(groups.last.provider, 'B Co');
    });
  });

  test('board snapshot is 10 closed + 6 open, open led by Kimi K3.1 Pro', () {
    expect(aiBoardSnapshot.where((e) => !e.openSource).length, 10);
    final open = aiBoardSnapshot.where((e) => e.openSource).toList();
    expect(open.length, 6);
    expect(open.first.name, 'Kimi K3.1 Pro');
  });

  group('ai labels and subtitle', () {
    final l10n = loadAppLocalizations(const Locale('zh'));

    test(
      'capability and price tier labels localize, unknown passes through',
      () {
        expect(aiCapabilityLabel(l10n, 'vision'), l10n.aiCapVision);
        expect(aiCapabilityLabel(l10n, 'image'), l10n.aiCapVision);
        expect(aiCapabilityLabel(l10n, 'tools'), l10n.aiCapTools);
        expect(aiCapabilityLabel(l10n, 'reasoning'), l10n.aiCapReasoning);
        expect(aiCapabilityLabel(l10n, 'streaming'), l10n.aiCapStreaming);
        expect(aiCapabilityLabel(l10n, 'audio'), 'audio');
        expect(aiPriceTierLabel(l10n, 'flagship'), l10n.aiPriceTierFlagship);
        expect(aiPriceTierLabel(l10n, 'standard'), l10n.aiPriceTierStandard);
        expect(aiPriceTierLabel(l10n, 'economy'), l10n.aiPriceTierEconomy);
        expect(aiPriceTierLabel(l10n, 'free'), l10n.aiPriceTierFree);
        expect(aiPriceTierLabel(l10n, 'custom'), 'custom');
      },
    );

    test('subtitle joins tagline, tier, context and capabilities', () {
      const model = XboardAiModel(
        id: 'moonshotai/kimi-k3.1-pro',
        name: 'Kimi K3.1 Pro',
        tagline: '开源最强档',
        priceTier: 'standard',
        contextLength: 262144,
        capabilities: ['tools', 'streaming'],
      );
      final subtitle = aiModelSubtitle(l10n, model);
      expect(subtitle, contains('开源最强档'));
      expect(subtitle, contains(l10n.aiPriceTierStandard));
      expect(subtitle, contains('262.1K'));
      expect(subtitle, contains(l10n.aiCapTools));
      expect(aiModelSubtitle(l10n, const XboardAiModel(id: 'x')), '');
    });
  });

  group('GlobalState.canCrashCoreFor', () {
    test('only debug or dev env may crash the core', () {
      expect(
        GlobalState.canCrashCoreFor(isDebug: true, appEnv: 'stable'),
        isTrue,
      );
      expect(
        GlobalState.canCrashCoreFor(isDebug: false, appEnv: 'dev'),
        isTrue,
      );
      expect(
        GlobalState.canCrashCoreFor(isDebug: false, appEnv: 'stable'),
        isFalse,
      );
      expect(
        GlobalState.canCrashCoreFor(isDebug: false, appEnv: 'pre'),
        isFalse,
      );
    });
  });

  test('pending model notifier hands a pick to the chat once', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(aiPendingModelProvider), isNull);
    container.read(aiPendingModelProvider.notifier).pick('kimi');
    expect(container.read(aiPendingModelProvider)?.id, 'kimi');
    expect(container.read(aiPendingModelProvider)?.nonce, 1);
    container.read(aiPendingModelProvider.notifier).pick('glm');
    expect(container.read(aiPendingModelProvider)?.id, 'glm');
    expect(container.read(aiPendingModelProvider)?.nonce, 2);
  });
}
