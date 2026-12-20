import 'dart:math' as math;

/// 雅思星图背单词纯逻辑：星图式样与交互为自有实现（话题星团、
/// 一词一画、学会点亮一颗星），不复制任何第三方软件的图标、文案
/// 与素材；调度用 FSRS 三变量（难度/稳定性/可提取性）自有实现，
/// 参数为 FSRS 公开默认权重。词库沿用服务端雅思词书：现网
/// 3500 词（ECDICT「ielts」标签 5038 词按词频取子集，MIT
/// 许可）、前 500 词免费；扩充词量走服务端词库导入，若导入
/// 公开 CC BY 4.0 数据集，词书 source 须写明数据集与许可并
/// 署名，不得冒充自有词库，也不得宣称未导入的词量。
const aiWordsLicenseNote =
    '记忆调度采用 FSRS（MIT 许可）；词库为 ECDICT 整理口径'
    '（MIT 许可），来源见词书说明；'
    '考试标签为整理口径，非官方大纲原文。';

class AiWord {
  const AiWord({
    required this.word,
    this.phonetic = '',
    this.phoneticUk = '',
    this.phoneticUs = '',
    this.pos = '',
    this.meaning = '',
    this.example = '',
    this.phrase = '',
    this.synonyms = '',
    this.root = '',
    this.tags = const [],
    this.frequency = 0,
    this.topic = '',
    this.illustrationUrl = '',
  });

  factory AiWord.fromJson(Map<String, Object?> json) {
    List<String> tagsOf(Object? raw) => switch (raw) {
      List() => [for (final item in raw) item.toString()],
      String() =>
        raw.split(RegExp(r'[,/ ]+')).where((e) => e.isNotEmpty).toList(),
      _ => const [],
    };
    String str(Object? value) => value?.toString() ?? '';
    return AiWord(
      word: str(json['word'] ?? json['name']).trim(),
      phonetic: str(json['phonetic'] ?? json['ipa']),
      phoneticUk: str(
        json['phonetic_uk'] ?? json['ipa_uk'] ?? json['uk_phonetic'],
      ),
      phoneticUs: str(
        json['phonetic_us'] ?? json['ipa_us'] ?? json['us_phonetic'],
      ),
      pos: str(json['pos'] ?? json['part_of_speech']),
      meaning: str(
        json['meaning'] ?? json['translation'] ?? json['definition'],
      ),
      example: str(json['example'] ?? json['sentence']),
      phrase: str(json['phrases'] ?? json['phrase']),
      synonyms: str(json['synonyms'] ?? json['synonym']),
      root: str(json['roots'] ?? json['root'] ?? json['etymology']),
      tags: tagsOf(json['tags'] ?? json['tag']),
      frequency: (json['frequency'] as num?)?.toInt() ?? 0,
      topic: str(json['topic']),
      illustrationUrl: str(json['illustration_url'] ?? json['illustrationUrl']),
    );
  }

  final String word;
  final String phonetic;
  final String phoneticUk;
  final String phoneticUs;
  final String pos;
  final String meaning;
  final String example;
  final String phrase;
  final String synonyms;
  final String root;
  final List<String> tags;
  final int frequency;
  final String topic;
  final String illustrationUrl;

  String get displayPhoneticUk => phoneticUk.isNotEmpty ? phoneticUk : phonetic;
  String get displayPhoneticUs => phoneticUs.isNotEmpty ? phoneticUs : phonetic;

  Map<String, Object?> toJson() => {
    'word': word,
    'phonetic': phonetic,
    'phonetic_uk': phoneticUk,
    'phonetic_us': phoneticUs,
    'pos': pos,
    'meaning': meaning,
    'example': example,
    'phrase': phrase,
    'synonyms': synonyms,
    'root': root,
    'tags': tags,
    'frequency': frequency,
    'topic': topic,
    'illustration_url': illustrationUrl,
  };
}

/// 词书清单兜底（服务端未就绪时只展示名称，不编造词数）。
/// 首发只上雅思一本，其余词书后续版本再上，客户端不展示。
const aiWordBookFallback = <({String id, String name})>[
  (id: 'ielts', name: '雅思'),
];

bool aiWordBookVisible(String id) => id == 'ielts';

class AiWordBook {
  const AiWordBook({
    required this.id,
    required this.name,
    this.wordCount = 0,
    this.sizeBytes = 0,
    this.version = '',
    this.source = '',
    this.description = '',
    this.isTrial = false,
  });

  factory AiWordBook.fromJson(Map<String, Object?> json) => AiWordBook(
    id: '${json['key'] ?? json['id'] ?? ''}',
    name: '${json['name'] ?? json['title'] ?? ''}',
    wordCount: (json['word_count'] as num?)?.toInt() ?? 0,
    sizeBytes:
        (json['download_size'] as num?)?.toInt() ??
        (json['size_bytes'] as num?)?.toInt() ??
        0,
    version: '${json['version'] ?? ''}',
    source: '${json['source'] ?? ''}',
    description: '${json['description'] ?? ''}',
    isTrial: json['is_trial'] == true || json['key'] == 'trial',
  );

  final String id;
  final String name;
  final int wordCount;
  final int sizeBytes;
  final String version;
  final String source;
  final String description;
  final bool isTrial;
}

/// Server download/sync payloads (`/ai/vocab/books/{key}/download|sync`):
/// download carries `words`, sync carries `changed` rows whose
/// `status` is `deleted`/`disabled` for tombstones.
({
  String version,
  List<AiWord> words,
  List<String> deleted,
  bool hasUpdate,
  int lockedCount,
})
aiWordBookPayloadFromJson(Map<String, Object?> data) {
  final changed = data['changed'];
  final rows = data['words'] ?? changed;
  final words = <AiWord>[];
  final deleted = <String>[];
  if (rows is List) {
    for (final item in rows) {
      if (item is! Map) continue;
      final map = item.cast<String, Object?>();
      final word = AiWord.fromJson(map);
      if (word.word.isEmpty) continue;
      final status = '${map['status'] ?? 'active'}';
      if (changed is List && status != 'active') {
        deleted.add(word.word);
      } else {
        words.add(word);
      }
    }
  }
  final rawDeleted = data['deleted'];
  if (rawDeleted is List) {
    deleted.addAll([for (final item in rawDeleted) item.toString()]);
  }
  return (
    version: '${data['version'] ?? ''}',
    words: words,
    deleted: deleted,
    hasUpdate: data['has_update'] is bool ? data['has_update'] == true : true,
    lockedCount: (data['locked_count'] as num?)?.toInt() ?? 0,
  );
}

Map<String, Object?> aiWordProgressToServerItem(
  String word,
  AiWordProgress progress,
) => {
  'word': word,
  'state': progress.toJson(),
  'mastered': progress.mastered,
  'favorite': progress.favorite,
  'wrong_count': progress.lapses,
  'client_updated_at': progress.updatedAt,
};

AiWordProgress aiWordProgressFromServerItem(Map<String, Object?> item) {
  final state = item['state'];
  final base = state is Map
      ? AiWordProgress.fromJson(state.cast<String, Object?>())
      : const AiWordProgress();
  final clientAt = (item['client_updated_at'] as num?)?.toInt() ?? 0;
  return base.copyWith(
    mastered: item['mastered'] == true || base.mastered,
    favorite: item['favorite'] == true || base.favorite,
    wrong: ((item['wrong_count'] as num?)?.toInt() ?? 0) > 0 || base.wrong,
    updatedAt: clientAt > base.updatedAt ? clientAt : base.updatedAt,
  );
}

/// FSRS rating: 重来 / 困难 / 良好 / 简单.
enum AiFsrsRating { again, hard, good, easy }

extension AiFsrsRatingValue on AiFsrsRating {
  int get grade => index + 1;
  String get label => switch (this) {
    AiFsrsRating.again => '重来',
    AiFsrsRating.hard => '困难',
    AiFsrsRating.good => '良好',
    AiFsrsRating.easy => '简单',
  };
}

/// Per-word memory state. [stability] days, [difficulty] 1–10.
class AiWordProgress {
  const AiWordProgress({
    this.stability = 0,
    this.difficulty = 5,
    this.reps = 0,
    this.lapses = 0,
    this.dueAt = 0,
    this.lastReviewAt = 0,
    this.mastered = false,
    this.favorite = false,
    this.wrong = false,
    this.updatedAt = 0,
  });

  factory AiWordProgress.fromJson(Map<String, Object?> json) => AiWordProgress(
    stability: (json['stability'] as num?)?.toDouble() ?? 0,
    difficulty: (json['difficulty'] as num?)?.toDouble() ?? 5,
    reps: (json['reps'] as num?)?.toInt() ?? 0,
    lapses: (json['lapses'] as num?)?.toInt() ?? 0,
    dueAt: (json['due_at'] as num?)?.toInt() ?? 0,
    lastReviewAt: (json['last_review_at'] as num?)?.toInt() ?? 0,
    mastered: json['mastered'] == true,
    favorite: json['favorite'] == true,
    wrong: json['wrong'] == true,
    updatedAt: (json['updated_at'] as num?)?.toInt() ?? 0,
  );

  final double stability;
  final double difficulty;
  final int reps;
  final int lapses;
  final int dueAt;
  final int lastReviewAt;
  final bool mastered;
  final bool favorite;
  final bool wrong;
  final int updatedAt;

  bool get isNew => reps == 0;
  bool due(DateTime now) =>
      !mastered && reps > 0 && dueAt <= now.millisecondsSinceEpoch;

  Map<String, Object?> toJson() => {
    'stability': stability,
    'difficulty': difficulty,
    'reps': reps,
    'lapses': lapses,
    'due_at': dueAt,
    'last_review_at': lastReviewAt,
    'mastered': mastered,
    'favorite': favorite,
    'wrong': wrong,
    'updated_at': updatedAt,
  };

  AiWordProgress copyWith({
    double? stability,
    double? difficulty,
    int? reps,
    int? lapses,
    int? dueAt,
    int? lastReviewAt,
    bool? mastered,
    bool? favorite,
    bool? wrong,
    int? updatedAt,
  }) => AiWordProgress(
    stability: stability ?? this.stability,
    difficulty: difficulty ?? this.difficulty,
    reps: reps ?? this.reps,
    lapses: lapses ?? this.lapses,
    dueAt: dueAt ?? this.dueAt,
    lastReviewAt: lastReviewAt ?? this.lastReviewAt,
    mastered: mastered ?? this.mastered,
    favorite: favorite ?? this.favorite,
    wrong: wrong ?? this.wrong,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}

/// FSRS scheduler (self implementation of the published FSRS-4.5
/// formulas with default weights; target retention 0.9).
abstract final class AiFsrs {
  static const _w = [
    0.4872,
    1.4003,
    3.7145,
    13.8206,
    5.1618,
    1.2298,
    0.8975,
    0.031,
    1.6474,
    0.1367,
    1.0461,
    2.1072,
    0.0793,
    0.3246,
    1.587,
    0.2272,
    2.8755,
  ];
  static const _decay = -0.5;
  static const _factor = 19 / 81;

  static double retrievability(AiWordProgress progress, DateTime now) {
    if (progress.stability <= 0 || progress.lastReviewAt == 0) return 0;
    final elapsedDays =
        (now.millisecondsSinceEpoch - progress.lastReviewAt) / 86400000;
    if (elapsedDays <= 0) return 1;
    return math
        .pow(1 + _factor * elapsedDays / progress.stability, _decay)
        .toDouble();
  }

  static double _initialStability(int grade) => _w[grade - 1];

  static double _initialDifficulty(int grade) =>
      (_w[4] - math.exp(_w[5] * (grade - 1)) + 1).clamp(1, 10).toDouble();

  static double _nextDifficulty(double difficulty, int grade) {
    final delta = -_w[6] * (grade - 3);
    final damped = difficulty + delta * (10 - difficulty) / 9;
    final meanReversion = _w[7] * _initialDifficulty(4) + (1 - _w[7]) * damped;
    return meanReversion.clamp(1, 10).toDouble();
  }

  static double _recallStability(
    double difficulty,
    double stability,
    double retrievability,
    int grade,
  ) {
    final hardPenalty = grade == 2 ? _w[15] : 1.0;
    final easyBonus = grade == 4 ? _w[16] : 1.0;
    return stability *
        (1 +
            math.exp(_w[8]) *
                (11 - difficulty) *
                math.pow(stability, -_w[9]) *
                (math.exp(_w[10] * (1 - retrievability)) - 1) *
                hardPenalty *
                easyBonus);
  }

  static double _forgetStability(
    double difficulty,
    double stability,
    double retrievability,
  ) =>
      _w[11] *
      math.pow(difficulty, -_w[12]) *
      (math.pow(stability + 1, _w[13]) - 1) *
      math.exp(_w[14] * (1 - retrievability));

  /// Interval in days for target retention 0.9.
  static int intervalDays(double stability) {
    if (stability.isNaN || stability <= 0) return 0;
    if (!stability.isFinite) return 36500;
    final days = stability / _factor * (math.pow(0.9, 1 / _decay) - 1);
    return days.round().clamp(1, 36500);
  }

  /// Preview interval for each rating button.
  static int previewDays(
    AiWordProgress progress,
    AiFsrsRating rating,
    DateTime now,
  ) {
    if (rating == AiFsrsRating.again) return 0;
    final next = review(progress, rating, now);
    return intervalDays(next.stability);
  }

  static AiWordProgress review(
    AiWordProgress progress,
    AiFsrsRating rating,
    DateTime now,
  ) {
    final grade = rating.grade;
    final nowMs = now.millisecondsSinceEpoch;
    double stability;
    double difficulty;
    if (progress.isNew || progress.stability <= 0) {
      stability = _initialStability(grade);
      difficulty = _initialDifficulty(grade);
    } else {
      final r = retrievability(progress, now);
      difficulty = _nextDifficulty(progress.difficulty, grade);
      stability = grade == 1
          ? _forgetStability(difficulty, progress.stability, r)
          : _recallStability(difficulty, progress.stability, r, grade);
    }
    final days = grade == 1 ? 0 : intervalDays(stability);
    final due = grade == 1 ? nowMs + 10 * 60 * 1000 : nowMs + days * 86400000;
    return progress.copyWith(
      stability: stability,
      difficulty: difficulty,
      reps: progress.reps + 1,
      lapses: progress.lapses + (grade == 1 ? 1 : 0),
      dueAt: due,
      lastReviewAt: nowMs,
      wrong: grade == 1 ? true : progress.wrong,
      mastered: stability >= 180 && grade >= 3 ? true : progress.mastered,
      updatedAt: nowMs,
    );
  }
}

/// 艾宾浩斯回退阶梯（FSRS 不可用时口径，方案 1.12）。
const aiEbbinghausSteps = [
  Duration(minutes: 5),
  Duration(minutes: 30),
  Duration(hours: 12),
  Duration(days: 1),
  Duration(days: 2),
  Duration(days: 4),
  Duration(days: 7),
  Duration(days: 15),
];

/// Merge two progress maps; per word the newer updatedAt wins,
/// favorite/wrong/mastered flags union so nothing is lost offline.
Map<String, AiWordProgress> aiMergeWordProgress(
  Map<String, AiWordProgress> local,
  Map<String, AiWordProgress> remote,
) {
  final merged = {...local};
  for (final entry in remote.entries) {
    final mine = merged[entry.key];
    if (mine == null) {
      merged[entry.key] = entry.value;
      continue;
    }
    final newer = entry.value.updatedAt >= mine.updatedAt ? entry.value : mine;
    merged[entry.key] = newer.copyWith(
      favorite: mine.favorite || entry.value.favorite,
      wrong: mine.wrong || entry.value.wrong,
      mastered: mine.mastered || entry.value.mastered,
    );
  }
  return merged;
}

/// Trial progress migration into a formal book: same word keeps the
/// trial record; trial-only words stay for the 生词本. Returns the
/// merged map and how many trial words were learned/mastered.
({Map<String, AiWordProgress> merged, int migrated, int mastered})
aiMigrateTrialProgress(
  Map<String, AiWordProgress> trial,
  Map<String, AiWordProgress> book,
  Set<String> bookWords,
) {
  var migrated = 0;
  var mastered = 0;
  final merged = {...book};
  for (final entry in trial.entries) {
    if (entry.value.isNew) continue;
    migrated++;
    if (entry.value.mastered) mastered++;
    if (bookWords.contains(entry.key)) {
      final existing = merged[entry.key];
      merged[entry.key] =
          existing == null || entry.value.updatedAt >= existing.updatedAt
          ? entry.value
          : existing;
    }
  }
  return (merged: merged, migrated: migrated, mastered: mastered);
}

/// Distractors for 看词选义： prefer words sharing a first letter or
/// similar length, deterministic for a given seed.
List<AiWord> aiWordDistractors(
  AiWord target,
  List<AiWord> pool, {
  int count = 3,
  int seed = 0,
}) {
  final candidates =
      [
        for (final word in pool)
          if (word.word.toLowerCase() != target.word.toLowerCase() &&
              word.meaning.isNotEmpty &&
              word.meaning != target.meaning)
            word,
      ]..sort((a, b) {
        int score(AiWord word) =>
            (word.word.startsWith(target.word[0]) ? 0 : 2) +
            ((word.word.length - target.word.length).abs() <= 2 ? 0 : 1);
        final byScore = score(a).compareTo(score(b));
        if (byScore != 0) return byScore;
        return (a.word.hashCode ^ seed).compareTo(b.word.hashCode ^ seed);
      });
  return candidates.take(count).toList();
}

/// 雅思星图背单词权益（服务端契约 GET ai/vocab/entitlement）：
/// 免费版词书限量 + AI 陪练每日少量；3 天 Pro 体验与 Pro 终身
/// 买断不限。价格以服务端下发为准，缺省值只作离线兜底展示。
class AiVocabEntitlement {
  const AiVocabEntitlement({
    this.isPro = false,
    this.inTrial = false,
    this.trialEndsAt,
    this.proPurchasedAt,
    this.refundableUntil,
    this.promoPriceCents = 29800,
    this.regularPriceCents = 49800,
    this.promoActive = true,
    this.freeWordLimit = 500,
    this.coachFreeDaily = 10,
    this.coachUsedToday = 0,
  });

  factory AiVocabEntitlement.fromJson(Map<String, Object?> json) {
    DateTime? timeOf(Object? raw) => switch (raw) {
      num() => DateTime.fromMillisecondsSinceEpoch(
        raw > 100000000000 ? raw.toInt() : raw.toInt() * 1000,
      ),
      String() => DateTime.tryParse(raw),
      _ => null,
    };
    int intOf(String key, int fallback) =>
        (json[key] as num?)?.toInt() ?? fallback;
    // 服务端价格在 prices 嵌套对象内（promo_cents/regular_cents/
    // promo_active），平铺字段作兼容兜底。
    final prices = json['prices'] is Map
        ? Map<String, Object?>.from(json['prices'] as Map)
        : const <String, Object?>{};
    int priceOf(String nested, String flat, int fallback) =>
        (prices[nested] as num?)?.toInt() ?? intOf(flat, fallback);
    return AiVocabEntitlement(
      isPro: json['is_pro'] == true,
      inTrial: json['in_trial'] == true,
      trialEndsAt: timeOf(json['trial_ends_at']),
      proPurchasedAt: timeOf(json['pro_purchased_at']),
      refundableUntil: timeOf(json['refundable_until']),
      promoPriceCents: priceOf('promo_cents', 'promo_price_cents', 29800),
      regularPriceCents: priceOf('regular_cents', 'regular_price_cents', 49800),
      promoActive: (prices['promo_active'] ?? json['promo_active']) != false,
      freeWordLimit: intOf('free_word_limit', 500),
      coachFreeDaily: intOf('coach_free_daily', 10),
      coachUsedToday: intOf('coach_used_today', 0),
    );
  }

  final bool isPro;
  final bool inTrial;
  final DateTime? trialEndsAt;
  final DateTime? proPurchasedAt;
  final DateTime? refundableUntil;
  final int promoPriceCents;
  final int regularPriceCents;
  final bool promoActive;
  final int freeWordLimit;
  final int coachFreeDaily;
  final int coachUsedToday;

  bool get fullAccess => isPro || inTrial;
  int get priceCents => promoActive ? promoPriceCents : regularPriceCents;
  int get coachRemaining =>
      fullAccess ? -1 : math.max(0, coachFreeDaily - coachUsedToday);

  bool refundableAt(DateTime now) =>
      isPro && refundableUntil != null && now.isBefore(refundableUntil!);

  int trialDaysLeft(DateTime now) {
    final end = trialEndsAt;
    if (!inTrial || end == null) return 0;
    final hours = end.difference(now).inHours;
    return hours <= 0 ? 0 : (hours / 24).ceil();
  }

  AiVocabEntitlement copyWith({int? coachUsedToday}) => AiVocabEntitlement(
    isPro: isPro,
    inTrial: inTrial,
    trialEndsAt: trialEndsAt,
    proPurchasedAt: proPurchasedAt,
    refundableUntil: refundableUntil,
    promoPriceCents: promoPriceCents,
    regularPriceCents: regularPriceCents,
    promoActive: promoActive,
    freeWordLimit: freeWordLimit,
    coachFreeDaily: coachFreeDaily,
    coachUsedToday: coachUsedToday ?? this.coachUsedToday,
  );
}

enum AiStarState { unlearned, learning, mastered, litToday, locked }

AiStarState aiStarStateOf(
  AiWordProgress progress, {
  required bool locked,
  required DateTime now,
}) {
  if (locked) return AiStarState.locked;
  if (progress.isNew) return AiStarState.unlearned;
  final last = DateTime.fromMillisecondsSinceEpoch(progress.lastReviewAt);
  final litToday =
      progress.lastReviewAt > 0 &&
      last.year == now.year &&
      last.month == now.month &&
      last.day == now.day;
  if (litToday) return AiStarState.litToday;
  return progress.mastered ? AiStarState.mastered : AiStarState.learning;
}

class AiStarPoint {
  const AiStarPoint({
    required this.word,
    required this.x,
    required this.y,
    required this.arm,
  });

  final AiWord word;
  final double x;
  final double y;
  final String arm;
}

/// 19 个雅思话题星团（自有归类口径）：服务端 topic 先按别名
/// 归一，未标话题的词按释义/例句关键词归类，兜底进综合学术。
const aiIeltsTopics = <String>[
  '教育学习',
  '科技网络',
  '环境自然',
  '健康医疗',
  '经济商业',
  '社会文化',
  '政府法律',
  '媒体传播',
  '交通城市',
  '食物农业',
  '运动休闲',
  '艺术文学',
  '历史地理',
  '心理情感',
  '工作职业',
  '家庭生活',
  '能源工业',
  '科学研究',
  '综合学术',
];

const _aiTopicAliases = <String, String>{
  '教育': '教育学习',
  '学习': '教育学习',
  'education': '教育学习',
  '科技': '科技网络',
  'technology': '科技网络',
  '环境': '环境自然',
  '自然': '环境自然',
  'environment': '环境自然',
  '健康': '健康医疗',
  '医疗': '健康医疗',
  'health': '健康医疗',
  '经济': '经济商业',
  '商业': '经济商业',
  'economy': '经济商业',
  'business': '经济商业',
  '社会': '社会文化',
  '文化': '社会文化',
  'society': '社会文化',
  'culture': '社会文化',
  '政府': '政府法律',
  '法律': '政府法律',
  'government': '政府法律',
  'law': '政府法律',
  '媒体': '媒体传播',
  'media': '媒体传播',
  '交通': '交通城市',
  '城市': '交通城市',
  'transport': '交通城市',
  '食物': '食物农业',
  '农业': '食物农业',
  'food': '食物农业',
  '运动': '运动休闲',
  'sport': '运动休闲',
  '艺术': '艺术文学',
  '文学': '艺术文学',
  'art': '艺术文学',
  '历史': '历史地理',
  '地理': '历史地理',
  'history': '历史地理',
  '心理': '心理情感',
  '情感': '心理情感',
  '工作': '工作职业',
  '职业': '工作职业',
  'work': '工作职业',
  '家庭': '家庭生活',
  '生活': '家庭生活',
  'family': '家庭生活',
  '能源': '能源工业',
  '工业': '能源工业',
  'energy': '能源工业',
  '科学': '科学研究',
  '研究': '科学研究',
  'science': '科学研究',
};

const _aiTopicKeywords = <String, List<String>>{
  '教育学习': ['学校', '学生', '教育', '学习', '课程', '考试', '教师', '大学', '知识'],
  '科技网络': ['科技', '网络', '电脑', '互联网', '软件', '数据', '手机', '技术', '电子'],
  '环境自然': ['环境', '自然', '气候', '污染', '动物', '植物', '森林', '海洋', '生态'],
  '健康医疗': ['健康', '疾病', '医生', '医院', '药物', '身体', '治疗', '饮食健康'],
  '经济商业': ['经济', '市场', '公司', '贸易', '价格', '投资', '消费', '金融', '商业'],
  '社会文化': ['社会', '文化', '社区', '传统', '习俗', '人口', '种族', '宗教'],
  '政府法律': ['政府', '法律', '政策', '犯罪', '法院', '选举', '权利', '法规'],
  '媒体传播': ['媒体', '新闻', '广告', '传播', '报纸', '电视', '出版', '记者'],
  '交通城市': ['交通', '城市', '道路', '车辆', '建筑', '住房', '公共', '旅行'],
  '食物农业': ['食物', '农业', '农民', '作物', '饮食', '烹饪', '粮食'],
  '运动休闲': ['运动', '比赛', '游戏', '休闲', '娱乐', '运动员', '健身'],
  '艺术文学': ['艺术', '文学', '音乐', '绘画', '小说', '诗歌', '电影', '戏剧'],
  '历史地理': ['历史', '地理', '古代', '世纪', '地区', '国家', '战争', '文明'],
  '心理情感': ['心理', '情感', '情绪', '感觉', '幸福', '压力', '性格', '态度'],
  '工作职业': ['工作', '职业', '雇员', '薪水', '职业生涯', '面试', '技能'],
  '家庭生活': ['家庭', '父母', '孩子', '婚姻', '日常', '朋友', '邻居'],
  '能源工业': ['能源', '工业', '工厂', '石油', '电力', '制造', '燃料'],
  '科学研究': ['科学', '研究', '实验', '理论', '发现', '证据', '分析', '现象'],
};

String aiIeltsTopicOf(AiWord word) {
  final raw = word.topic.trim();
  if (aiIeltsTopics.contains(raw)) return raw;
  final alias = _aiTopicAliases[raw] ?? _aiTopicAliases[raw.toLowerCase()];
  if (alias != null) return alias;
  final haystack = '${word.meaning} ${word.example} ${word.phrase}';
  var best = '综合学术';
  var bestScore = 0;
  for (final entry in _aiTopicKeywords.entries) {
    final score = entry.value.where(haystack.contains).length;
    if (score > bestScore) {
      bestScore = score;
      best = entry.key;
    }
  }
  return best;
}

/// 话题星团名（旧名保留给星图布局调用方）。
String aiStarArmOf(AiWord word) => aiIeltsTopicOf(word);

/// 星团布局：19 个话题各成一团，团心沿双圈排布，团内星点按
/// 黄金角螺旋确定性散开；同一词书每次打开位置一致，坐标在
/// [-1, 1] 内。返回星点与出现的话题（按 19 话题固定顺序）。
({List<AiStarPoint> stars, List<String> arms}) aiStarLayout(
  List<AiWord> words,
) {
  final byTopic = <String, List<AiWord>>{};
  for (final word in words) {
    byTopic.putIfAbsent(aiIeltsTopicOf(word), () => []).add(word);
  }
  final arms = [
    for (final topic in aiIeltsTopics)
      if (byTopic.containsKey(topic)) topic,
  ];
  final stars = <AiStarPoint>[];
  for (var topicIndex = 0; topicIndex < arms.length; topicIndex++) {
    final topic = arms[topicIndex];
    final members = [...byTopic[topic]!]
      ..sort((a, b) => a.word.toLowerCase().compareTo(b.word.toLowerCase()));
    final slot = aiIeltsTopics.indexOf(topic);
    final ring = slot == 18 ? 0.0 : (slot < 9 ? 0.42 : 0.78);
    final angle = slot == 18
        ? 0.0
        : (slot < 9 ? slot / 9 : (slot - 9) / 9) * 2 * math.pi;
    final centerX = ring * math.cos(angle);
    final centerY = ring * math.sin(angle) * 0.82;
    final spread = members.length <= 1
        ? 0.0
        : 0.16 + 0.1 * math.min(1, members.length / 400);
    for (var i = 0; i < members.length; i++) {
      final word = members[i];
      final t = members.length <= 1 ? 0.0 : i / members.length;
      final radius = spread * math.sqrt(t);
      final theta = i * 2.399963 + (word.word.hashCode & 0xff) / 0xff * 0.3;
      stars.add(
        AiStarPoint(
          word: word,
          x: (centerX + radius * math.cos(theta)).clamp(-1, 1).toDouble(),
          y: (centerY + radius * math.sin(theta) * 0.82)
              .clamp(-1, 1)
              .toDouble(),
          arm: topic,
        ),
      );
    }
  }
  return (stars: stars, arms: arms);
}

/// 每日计划：无考试日期按每日目标；有考试日期按剩余词数与
/// 剩余天数反推每日新词，复习量取 FSRS 到期数。
class AiDailyPlan {
  const AiDailyPlan({
    required this.remaining,
    required this.daysLeft,
    required this.newTargetToday,
    required this.reviewTargetToday,
    required this.doneToday,
    required this.onTrack,
  });

  final int remaining;
  final int? daysLeft;
  final int newTargetToday;
  final int reviewTargetToday;
  final int doneToday;
  final bool onTrack;
}

AiDailyPlan aiDailyPlan({
  required int total,
  required int learned,
  required int dueReview,
  required int dailyGoal,
  required int todayNew,
  required int todayReview,
  DateTime? examDate,
  required DateTime now,
}) {
  final remaining = math.max(0, total - learned);
  int? daysLeft;
  var suggested = dailyGoal;
  if (examDate != null) {
    final today = DateTime(now.year, now.month, now.day);
    final exam = DateTime(examDate.year, examDate.month, examDate.day);
    daysLeft = math.max(0, exam.difference(today).inDays);
    if (daysLeft > 0 && remaining > 0) {
      suggested = math.max(dailyGoal, (remaining / daysLeft).ceil());
    }
  }
  final newTarget = math.min(remaining + todayNew, suggested);
  return AiDailyPlan(
    remaining: remaining,
    daysLeft: daysLeft,
    newTargetToday: newTarget,
    reviewTargetToday: dueReview + todayReview,
    doneToday: todayNew + todayReview,
    onTrack: todayNew >= math.min(newTarget, suggested) || remaining == 0,
  );
}

/// FSRS 复习队列：到期词按到期时间升序，错词优先，同刻按
/// 可提取性升序（越忘越先复习）。
List<AiWord> aiReviewQueue(
  List<AiWord> words,
  Map<String, AiWordProgress> progress,
  DateTime now, {
  int limit = 200,
}) {
  AiWordProgress of(AiWord word) =>
      progress[word.word.toLowerCase()] ?? const AiWordProgress();
  final due = [
    for (final word in words)
      if (of(word).due(now) || (of(word).wrong && !of(word).isNew)) word,
  ];
  due.sort((a, b) {
    final pa = of(a);
    final pb = of(b);
    if (pa.wrong != pb.wrong) return pa.wrong ? -1 : 1;
    final byDue = pa.dueAt.compareTo(pb.dueAt);
    if (byDue != 0) return byDue;
    return AiFsrs.retrievability(
      pa,
      now,
    ).compareTo(AiFsrs.retrievability(pb, now));
  });
  return due.take(limit).toList();
}

/// 每日新词队列：未学词按词频（高频先）与字母序稳定排，
/// 只取今日目标剩余量。
List<AiWord> aiNewWordsQueue(
  List<AiWord> words,
  Map<String, AiWordProgress> progress, {
  required int targetToday,
  required int todayNew,
}) {
  final left = math.max(0, targetToday - todayNew);
  if (left == 0) return const [];
  final fresh = [
    for (final word in words)
      if ((progress[word.word.toLowerCase()] ?? const AiWordProgress()).isNew)
        word,
  ];
  fresh.sort((a, b) {
    final byFrequency = b.frequency.compareTo(a.frequency);
    return byFrequency != 0
        ? byFrequency
        : a.word.toLowerCase().compareTo(b.word.toLowerCase());
  });
  return fresh.take(left).toList();
}

enum AiQuestionType { chooseMeaning, fillSentence, listening, spelling }

extension AiQuestionTypeLabel on AiQuestionType {
  String get label => switch (this) {
    AiQuestionType.chooseMeaning => '选义',
    AiQuestionType.fillSentence => '看图补句',
    AiQuestionType.listening => '听音辨词',
    AiQuestionType.spelling => '拼写',
  };
}

AiQuestionType aiQuestionTypeAt(int position, AiWord word) {
  final type = AiQuestionType.values[position.abs() % 4];
  if (type == AiQuestionType.fillSentence && word.example.trim().isEmpty) {
    return AiQuestionType.chooseMeaning;
  }
  return type;
}

/// 例句挖空：把目标词（含常见词形变化后缀）替换成下划线。
String aiBlankExample(AiWord word) {
  final example = word.example.trim();
  if (example.isEmpty) return '';
  final escaped = RegExp.escape(word.word);
  final pattern = RegExp(
    '\\b$escaped(?:s|es|ed|ing|d)?\\b',
    caseSensitive: false,
  );
  if (!pattern.hasMatch(example)) return example;
  return example.replaceFirst(pattern, '______');
}
