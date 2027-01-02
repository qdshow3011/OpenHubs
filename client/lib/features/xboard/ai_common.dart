import 'package:shtong/l10n/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models.dart';

/// AI应用文字再缩小一号: 17pt body lands on 16pt, the 16.5pt reply
/// on about 15.5pt, system text size still respected.
const aiTextScaleFactor = 16 / 17;

/// 完善方案3字号档：缩小1号 17->15pt，缩小2号 17->13pt（等比），
/// 系统文字大小仍叠加生效。
const textScaleMinus1 = 15 / 17;
const textScaleMinus2 = 13 / 17;

Widget scaledText(BuildContext context, double factor, Widget child) {
  final scaler = MediaQuery.textScalerOf(context);
  return MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: TextScaler.linear(scaler.scale(1) * factor)),
    child: child,
  );
}

Widget aiSmallerText(BuildContext context, Widget child) =>
    scaledText(context, aiTextScaleFactor, child);

String aiCapabilityLabel(AppLocalizations l10n, String capability) {
  return switch (capability) {
    'image' || 'vision' => l10n.aiCapVision,
    'tools' => l10n.aiCapTools,
    'reasoning' => l10n.aiCapReasoning,
    'streaming' => l10n.aiCapStreaming,
    _ => capability,
  };
}

String aiPriceTierLabel(AppLocalizations l10n, String tier) {
  return switch (tier) {
    'flagship' => l10n.aiPriceTierFlagship,
    'standard' => l10n.aiPriceTierStandard,
    'economy' => l10n.aiPriceTierEconomy,
    'free' => l10n.aiPriceTierFree,
    _ => tier,
  };
}

/// 128000 -> 128K, 1048576 -> 1M, small counts verbatim.
String aiFormatTokens(int count) {
  String scaled(double value, String suffix) {
    final text = value.toStringAsFixed(1);
    return '${text.endsWith('.0') ? text.substring(0, text.length - 2) : text}$suffix';
  }

  if (count >= 1000000) return scaled(count / 1000000, 'M');
  if (count >= 1000) return scaled(count / 1000, 'K');
  return count.toString();
}

/// One-line model summary shared by the picker and the featured cards:
/// positioning, price tier, context and capability labels.
String aiModelSubtitle(AppLocalizations l10n, XboardAiModel model) {
  return [
    if (model.tagline.isNotEmpty) model.tagline,
    if (model.priceTier.isNotEmpty) aiPriceTierLabel(l10n, model.priceTier),
    if (model.contextLength > 0)
      '${l10n.aiContextLength} ${aiFormatTokens(model.contextLength)}',
    for (final capability in model.capabilities)
      aiCapabilityLabel(l10n, capability),
  ].join(' · ');
}

/// Featured groups as the panel ships them; on an older panel (no
/// `featured_models`) the catalog is grouped by company locally so the
/// model tab still renders grouped cards.
List<XboardAiFeaturedGroup> aiFeaturedGroupsOf(XboardAiOverview overview) {
  if (overview.featuredGroups.isNotEmpty) return overview.featuredGroups;
  final groups = <String, List<XboardAiModel>>{};
  final companies = <String, String>{};
  for (final model in overview.chatModels) {
    final key = model.provider.isEmpty ? model.company : model.provider;
    groups.putIfAbsent(key, () => []).add(model);
    companies[key] = model.company.isEmpty ? key : model.company;
  }
  return [
    for (final entry in groups.entries)
      XboardAiFeaturedGroup(
        provider: entry.key,
        company: companies[entry.key] ?? entry.key,
        models: entry.value,
      ),
  ];
}

/// The balanced default: a featured standard model first, then any
/// standard model, then the first chat model.
XboardAiModel? aiBalancedModel(List<XboardAiModel> models) {
  for (final model in models) {
    if (model.isFeatured && model.priceTier == 'standard') return model;
  }
  for (final model in models) {
    if (model.priceTier == 'standard') return model;
  }
  for (final model in models) {
    if (model.isFeatured) return model;
  }
  return models.isEmpty ? null : models.first;
}

/// Model handed to the chat from elsewhere (config page AI模型配置):
/// setting it auto-configures the chat on next build, context kept.
class AiPendingModelNotifier extends Notifier<({String id, int nonce})?> {
  @override
  ({String id, int nonce})? build() => null;

  void pick(String id) {
    state = (id: id, nonce: (state?.nonce ?? 0) + 1);
  }
}

final aiPendingModelProvider =
    NotifierProvider<AiPendingModelNotifier, ({String id, int nonce})?>(
      AiPendingModelNotifier.new,
    );

/// Curated trial board snapshot (scheme section 1, 2026-12-12): used
/// only until the panel's daily board sync reports index/open-source
/// fields, after which the synced board wins.
class AiBoardEntry {
  const AiBoardEntry(this.name, this.vendor, this.index, this.openSource);

  final String name;
  final String vendor;
  final double index;
  final bool openSource;
}

const aiBoardSnapshot = <AiBoardEntry>[
  AiBoardEntry('Claude Fable 5.2', 'Anthropic', 65, false),
  AiBoardEntry('GPT-6.3 Astra', 'OpenAI', 64, false),
  AiBoardEntry('Gemini 4 Neon', 'Google', 62, false),
  AiBoardEntry('GPT-6.2 Astra', 'OpenAI', 62, false),
  AiBoardEntry('Gemini 4 Carbon', 'Google', 60, false),
  AiBoardEntry('Claude Opus 5.5', 'Anthropic', 59, false),
  AiBoardEntry('GPT-6 Astra', 'OpenAI', 57, false),
  AiBoardEntry('GPT-6.2 Sol', 'OpenAI', 57, false),
  AiBoardEntry('Claude Sonnet 5.5', 'Anthropic', 55, false),
  AiBoardEntry('GPT-6.1 Sol', 'OpenAI', 55, false),
  AiBoardEntry('Kimi K3.1 Pro', 'Moonshot AI', 47, true),
  AiBoardEntry('MiniMax-M4', 'MiniMax', 47, true),
  AiBoardEntry('MiMo-V2.6-Pro', 'Xiaomi', 46, true),
  AiBoardEntry('GLM-5.4', 'Z.ai', 42, true),
  AiBoardEntry('Amazon Ergo 1.0', 'Amazon', 38, true),
  AiBoardEntry('DeepSeek V4.1 Flash', 'DeepSeek', 32, true),
];

/// One trial-board row: the catalog model plus board metadata (from the
/// synced board when present, else the snapshot match).
class AiTrialRow {
  const AiTrialRow({
    required this.model,
    required this.vendor,
    required this.index,
    required this.openSource,
  });

  final XboardAiModel model;
  final String vendor;
  final double? index;
  final bool openSource;
}

String _boardKey(String value) =>
    value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

/// The 16-model trial board split 闭源精选 / 开源精选， each sorted by
/// intelligence index descending. Synced board fields win; snapshot
/// name matching fills in on older panels. Models outside the board
/// stay callable by virtual keys but are not listed for trial. When
/// neither source knows any model, the featured catalog is listed as
/// closed so the trial page is never empty.
({List<AiTrialRow> closed, List<AiTrialRow> open}) aiTrialBoardOf(
  XboardAiOverview overview,
) {
  final rows = <AiTrialRow>[];
  for (final model in overview.chatModels) {
    AiBoardEntry? snapshot;
    for (final entry in aiBoardSnapshot) {
      if (_boardKey(entry.name) == _boardKey(model.name) ||
          _boardKey(model.id).contains(_boardKey(entry.name))) {
        snapshot = entry;
        break;
      }
    }
    final index = model.intelligenceIndex ?? snapshot?.index;
    final open = model.openSource ?? snapshot?.openSource;
    if (index == null && open == null && snapshot == null) continue;
    rows.add(
      AiTrialRow(
        model: model,
        vendor: model.company.isNotEmpty
            ? model.company
            : (snapshot?.vendor ?? model.provider),
        index: index,
        openSource: open ?? false,
      ),
    );
  }
  if (rows.isEmpty) {
    for (final group in aiFeaturedGroupsOf(overview)) {
      for (final model in group.models) {
        rows.add(
          AiTrialRow(
            model: model,
            vendor: group.company,
            index: model.intelligenceIndex,
            openSource: model.openSource ?? false,
          ),
        );
      }
    }
  }
  int byIndex(AiTrialRow a, AiTrialRow b) {
    final index = (b.index ?? -1).compareTo(a.index ?? -1);
    if (index != 0) return index;
    final rank = (a.model.boardRank == 0 ? 1 << 30 : a.model.boardRank)
        .compareTo(b.model.boardRank == 0 ? 1 << 30 : b.model.boardRank);
    if (rank != 0) return rank;
    return a.model.featuredSort.compareTo(b.model.featuredSort);
  }

  final closed = [
    for (final row in rows)
      if (!row.openSource) row,
  ]..sort(byIndex);
  final open = [
    for (final row in rows)
      if (row.openSource) row,
  ]..sort(byIndex);
  return (closed: closed.take(10).toList(), open: open.take(6).toList());
}

/// Default trial model: Claude Sonnet 5.5 (balanced) when on the board,
/// else the balanced catalog pick.
XboardAiModel? aiTrialDefaultModel(XboardAiOverview overview) {
  final board = aiTrialBoardOf(overview);
  for (final row in board.closed) {
    if (_boardKey(row.model.name).contains('sonnet55')) return row.model;
  }
  return aiBalancedModel(overview.chatModels);
}

/// True while the AI history drawer is open; the home shell hides the
/// bottom four tabs then, and restores them on close.
class AiDrawerOpenNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) {
    if (state != value) state = value;
  }
}

final aiDrawerOpenProvider = NotifierProvider<AiDrawerOpenNotifier, bool>(
  AiDrawerOpenNotifier.new,
);

/// CNY price per 1M tokens for one side: the panel's CNY price when
/// synced, else the USD base price converted at the synced Token
/// rate (multiplier x USD/CNY, 方案十 Token费率下发）; null when
/// neither is known. Free models stay ¥0.
double? aiModelCnySidePrice(
  double? cnyPer1m,
  double? usdPerToken,
  XboardPricing? pricing,
) {
  if (cnyPer1m != null) return cnyPer1m;
  if (usdPerToken == null) return null;
  if (usdPerToken == 0) return 0;
  final multiplier = pricing?.tokenMultiplier;
  final rate = pricing?.exchangeRate;
  if (multiplier == null || rate == null) return null;
  return usdPerToken * multiplier * rate * 1000000;
}

/// Combined CNY price per 1M tokens (input + output), null when the
/// panel has not priced the model in CNY yet and no synced Token
/// rate can convert the USD base price.
double? aiModelCnyPrice(XboardAiModel model, [XboardPricing? pricing]) {
  final input = aiModelCnySidePrice(
    model.promptPriceCnyPer1m,
    model.promptPrice,
    pricing,
  );
  final output = aiModelCnySidePrice(
    model.completionPriceCnyPer1m,
    model.completionPrice,
    pricing,
  );
  if (input == null && output == null) return null;
  return (input ?? 0) + (output ?? 0);
}

/// Cheapest model of the curated board (plan3 item 8): lowest combined
/// CNY unit price; USD list price only when no board model carries a
/// CNY price, so units never mix in one comparison.
XboardAiModel? aiCheapestBoardModel(XboardAiOverview overview) {
  final board = aiTrialBoardOf(overview);
  final models = [
    for (final row in board.closed) row.model,
    for (final row in board.open) row.model,
  ];
  if (models.isEmpty) return null;
  final priced = [
    for (final model in models)
      if (aiModelCnyPrice(model) != null) model,
  ];
  if (priced.isNotEmpty) {
    priced.sort((a, b) => aiModelCnyPrice(a)!.compareTo(aiModelCnyPrice(b)!));
    return priced.first;
  }
  final usd = [...models]
    ..sort((a, b) {
      final priceA =
          (a.promptPrice ?? double.infinity) +
          (a.completionPrice ?? double.infinity);
      final priceB =
          (b.promptPrice ?? double.infinity) +
          (b.completionPrice ?? double.infinity);
      return priceA.compareTo(priceB);
    });
  return usd.first;
}

/// The model the chat starts on （方案十一 1.10): a manual pick wins
/// while it stays in the client pool （顶级4/开源3/免费3); rotated
/// out it rolls over to the highest-ranked model of the same
/// category and the caller提示s. Otherwise the default is not
/// pinned: the first available free model in rank order,顺延 as
/// the free list rotates; only when no free model is available
/// does it fall to the cheapest board model (caller明示扣费 via
/// [noFree]). A panel-specified default (`default_mode:
/// specified`) is honoured between manual and free.
({XboardAiModel? model, XboardAiModel? replacedFrom, bool noFree})
aiDefaultModelResolution(
  XboardAiOverview overview, {
  String? storedDefaultId,
  bool storedManual = false,
}) {
  final board = aiCategorizedModels(overview);
  final pool = [...board.top, ...board.open, ...board.free];
  if (storedManual) {
    final manual = overview.modelById(storedDefaultId);
    if (manual != null) {
      if (pool.isEmpty || pool.any((model) => model.id == manual.id)) {
        return (model: manual, replacedFrom: null, noFree: false);
      }
      final sameCategory = switch (aiModelGroupOf(manual)) {
        AiModelGroup.top => board.top,
        AiModelGroup.open => board.open,
        AiModelGroup.free => board.free,
      };
      final rollover =
          sameCategory.firstOrNull ??
          board.free.firstOrNull ??
          aiCheapestBoardModel(overview) ??
          pool.firstOrNull;
      return (
        model: rollover,
        replacedFrom: manual,
        noFree: board.free.isEmpty && rollover != null,
      );
    }
  }
  final panel = overview.modelById(overview.chatSettings.defaultModel);
  if (panel != null &&
      (pool.isEmpty || pool.any((model) => model.id == panel.id)) &&
      (overview.chatSettings.defaultSpecified ||
          overview.chatSettings.defaultModelSource.isNotEmpty)) {
    return (
      model: panel,
      replacedFrom: null,
      noFree: overview.chatSettings.defaultModelSource == 'cheapest',
    );
  }
  final free = board.free.firstOrNull;
  if (free != null) return (model: free, replacedFrom: null, noFree: false);
  final fallback =
      aiCheapestBoardModel(overview) ??
      overview.modelById(overview.chatSettings.defaultModel) ??
      aiBalancedModel(overview.chatModels);
  return (model: fallback, replacedFrom: null, noFree: fallback != null);
}

XboardAiModel? aiManualOrCheapestModel(
  XboardAiOverview overview, {
  String? storedDefaultId,
  bool storedManual = false,
}) => aiDefaultModelResolution(
  overview,
  storedDefaultId: storedDefaultId,
  storedManual: storedManual,
).model;

/// Next auto key name (plan3 item 9): BH-001, BH-002, ... continuing
/// after the highest existing BH number so names never collide.
String nextBhKeyName(Iterable<String> existingNames) {
  var highest = 0;
  final pattern = RegExp(r'^BH-(\d+)$', caseSensitive: false);
  for (final name in existingNames) {
    final match = pattern.firstMatch(name.trim());
    if (match == null) continue;
    final value = int.tryParse(match.group(1)!) ?? 0;
    if (value > highest) highest = value;
  }
  return 'BH-${(highest + 1).toString().padLeft(3, '0')}';
}

/// 方案十 model categories: three groups — 顶级 / 开源 / 免费.
/// Managed by category, never by company; inside one category a
/// company appears at most once in the client pool.
enum AiModelGroup { top, open, free }

bool _aiModelFreePriced(XboardAiModel model) {
  final prompt = model.promptPrice;
  final completion = model.completionPrice;
  return model.priceTier == 'free' ||
      ((prompt ?? -1) == 0 && (completion ?? -1) == 0) ||
      (model.promptPriceCnyPer1m == 0 &&
          model.completionPriceCnyPer1m == 0 &&
          model.promptPriceCnyPer1m != null);
}

/// The synced category wins (`category` / `model_group` spellings).
/// On a panel that sends none the model is classified locally:
/// free-priced is 免费， open-weights is 开源， everything else 顶级.
AiModelGroup aiModelGroupOf(XboardAiModel model) {
  switch (model.modelGroup.trim().toLowerCase()) {
    case 'free' || '免费' || '免费模型' || '免费模型组':
      return AiModelGroup.free;
    case 'open' || 'open_source' || 'opensource' || '开源' || '开源模型' || '开源模型组':
      return AiModelGroup.open;
    case 'top' ||
        'flagship' ||
        'premium' ||
        'closed' ||
        '顶级' ||
        '顶级模型' ||
        '顶级模型组':
      return AiModelGroup.top;
  }
  if (_aiModelFreePriced(model)) return AiModelGroup.free;
  if (model.openSource == true) return AiModelGroup.open;
  return AiModelGroup.top;
}

/// Normalizes a synced category key to top/open/free.
String aiModelCategoryKey(String raw) {
  return switch (raw.trim().toLowerCase()) {
    'free' || '免费' || '免费模型' || '免费模型组' => 'free',
    'open' ||
    'open_source' ||
    'opensource' ||
    '开源' ||
    '开源模型' ||
    '开源模型组' => 'open',
    _ => 'top',
  };
}

/// Group heading with category and actual count （方案十）:
/// `顶级模型（4）`; a short category shows its real count, never
/// backfilled from another category or a second same-company model.
String aiModelGroupTitle(String label, int count) => '$label（$count）';

/// A model is slow when its probed first-token latency passes this;
/// slow models sort behind faster peers in the same category and are
/// labelled, never silently dropped （方案九第7项）.
const aiSlowFirstTokenMs = 8000;

bool aiModelIsSlow(XboardAiModel model) =>
    (model.firstTokenMs ?? 0) > aiSlowFirstTokenMs;

/// Client caps per category: 顶级 4 + 开源 3 + 免费 3 = 10.
const aiTopModelCap = 4;
const aiOpenModelCap = 3;
const aiFreeModelCap = 3;

/// The client model board: 顶级 4 / 开源 3 / 免费 3, one
/// model per company inside each category (the highest-ranked one;
/// a short category stays short and is shown with its real count).
/// The panel's synced `model_categories` wins in synced order;
/// without synced categories the catalog is classified locally.
/// Order inside a category is the synced group rank, then board
/// rank / intelligence; a probed-slow model sinks behind the rest
/// of its category.
({List<XboardAiModel> top, List<XboardAiModel> open, List<XboardAiModel> free})
aiCategorizedModels(XboardAiOverview overview) {
  final buckets = <AiModelGroup, List<XboardAiModel>>{
    AiModelGroup.top: [],
    AiModelGroup.open: [],
    AiModelGroup.free: [],
  };
  final seen = <String>{};
  void add(AiModelGroup group, XboardAiModel model) {
    if (model.id.isEmpty || !seen.add(model.id)) return;
    buckets[group]!.add(overview.modelById(model.id) ?? model);
  }

  if (overview.modelCategories.isNotEmpty) {
    for (final entry in overview.modelCategories.entries) {
      final group = switch (aiModelCategoryKey(entry.key)) {
        'free' => AiModelGroup.free,
        'open' => AiModelGroup.open,
        _ => AiModelGroup.top,
      };
      for (final model in entry.value) {
        if (model.isEmbedding) continue;
        add(group, model);
      }
    }
  } else {
    for (final model in overview.chatModels) {
      add(aiModelGroupOf(model), model);
    }
  }

  int rankOf(XboardAiModel model) {
    if (model.groupRank > 0) return model.groupRank;
    if (model.boardRank > 0) return model.boardRank;
    return 1 << 30;
  }

  List<XboardAiModel> finish(List<XboardAiModel> models, int cap) {
    final indexed = models.indexed.toList();
    indexed.sort((a, b) {
      final slow = (aiModelIsSlow(a.$2) ? 1 : 0).compareTo(
        aiModelIsSlow(b.$2) ? 1 : 0,
      );
      if (slow != 0) return slow;
      final rank = rankOf(a.$2).compareTo(rankOf(b.$2));
      if (rank != 0) return rank;
      final index = (b.$2.intelligenceIndex ?? -1).compareTo(
        a.$2.intelligenceIndex ?? -1,
      );
      if (index != 0) return index;
      return a.$1.compareTo(b.$1);
    });
    // One company, one model per category: keep the highest-ranked.
    final companies = <String>{};
    final result = <XboardAiModel>[];
    for (final (_, model) in indexed) {
      final company = model.company.trim().isNotEmpty
          ? model.company.trim().toLowerCase()
          : model.provider.trim().toLowerCase();
      if (company.isNotEmpty && !companies.add(company)) continue;
      result.add(model);
      if (result.length >= cap) break;
    }
    return result;
  }

  return (
    top: finish(buckets[AiModelGroup.top]!, aiTopModelCap),
    open: finish(buckets[AiModelGroup.open]!, aiOpenModelCap),
    free: finish(buckets[AiModelGroup.free]!, aiFreeModelCap),
  );
}
