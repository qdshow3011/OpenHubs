import 'package:shtong/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models.dart';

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
