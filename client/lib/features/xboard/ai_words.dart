import 'dart:math' as math;

/// 英语星图背单词纯逻辑（方案十一 1.12，星图升级）：自有实现，交互参照
/// TypeWords 的设计（不复制其 GPL 代码与词库）；调度用 FSRS
/// 三变量（难度/稳定性/可提取性）自有实现，参数为 FSRS 公开
/// 默认权重；词库口径参照 ECDICT（MIT）字段，试用词包为自编
/// 100 个日常高频基础词。关于页须列 FSRS、ECDICT 的 MIT 许可。
const aiWordsLicenseNote =
    '记忆调度采用 FSRS（MIT 许可）；词库字段口径参照 ECDICT（MIT 许可），'
    '考试标签为整理口径，非官方大纲原文。';

class AiWord {
  const AiWord({
    required this.word,
    this.phonetic = '',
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

  Map<String, Object?> toJson() => {
    'word': word,
    'phonetic': phonetic,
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

/// 试用词包：100 个简单单词，随客户端内置，打开即背。
/// 格式：word|phonetic|pos|meaning|example
const _trialRaw = '''
time|/taɪm/|n.|时间|Time flies when we are happy.
people|/ˈpiːpl/|n.|人们|Many people live in this city.
way|/weɪ/|n.|方式；道路|This is the best way to learn.
day|/deɪ/|n.|一天；白天|Have a nice day.
man|/mæn/|n.|男人|The man is my teacher.
thing|/θɪŋ/|n.|东西；事情|That is a good thing.
woman|/ˈwʊmən/|n.|女人|The woman smiles at us.
life|/laɪf/|n.|生活；生命|Life is full of surprises.
child|/tʃaɪld/|n.|孩子|The child is playing outside.
world|/wɜːrld/|n.|世界|We live in a big world.
school|/skuːl/|n.|学校|My school is near my home.
state|/steɪt/|n.|状态；州|He is in a good state today.
family|/ˈfæməli/|n.|家庭|My family is small and warm.
student|/ˈstuːdnt/|n.|学生|She is a hard-working student.
group|/ɡruːp/|n.|小组；团体|We work in a group.
country|/ˈkʌntri/|n.|国家；乡村|China is a large country.
problem|/ˈprɑːbləm/|n.|问题|We can solve this problem.
hand|/hænd/|n.|手|Raise your hand, please.
part|/pɑːrt/|n.|部分|This is part of my plan.
place|/pleɪs/|n.|地方|This is a quiet place.
case|/keɪs/|n.|情况；箱子|In this case, we wait.
week|/wiːk/|n.|周|I read a book every week.
company|/ˈkʌmpəni/|n.|公司；陪伴|She works for a big company.
system|/ˈsɪstəm/|n.|系统|The system works well.
program|/ˈproʊɡræm/|n.|程序；节目|This program is easy to use.
question|/ˈkwestʃən/|n.|问题|May I ask a question?
work|/wɜːrk/|n./v.|工作|I work from home today.
government|/ˈɡʌvərnmənt/|n.|政府|The government helps people.
number|/ˈnʌmbər/|n.|数字；号码|What is your phone number?
night|/naɪt/|n.|夜晚|Good night, sleep well.
point|/pɔɪnt/|n.|点；要点|That is a good point.
home|/hoʊm/|n.|家|I go home at six.
water|/ˈwɔːtər/|n.|水|Drink more water every day.
room|/ruːm/|n.|房间|My room is clean.
mother|/ˈmʌðər/|n.|母亲|My mother cooks well.
area|/ˈeriə/|n.|地区；面积|This area is very quiet.
money|/ˈmʌni/|n.|钱|Save money for the future.
story|/ˈstɔːri/|n.|故事|Tell me a story.
fact|/fækt/|n.|事实|That is a fact.
month|/mʌnθ/|n.|月|We meet once a month.
lot|/lɑːt/|n.|许多|Thanks a lot.
right|/raɪt/|adj.|正确的；右边的|You are right.
study|/ˈstʌdi/|v.|学习|I study English every morning.
book|/bʊk/|n.|书|This book is interesting.
eye|/aɪ/|n.|眼睛|Close your eyes and rest.
job|/dʒɑːb/|n.|工作|He found a new job.
word|/wɜːrd/|n.|单词；话|Learn ten words a day.
business|/ˈbɪznəs/|n.|生意；业务|Business is good this year.
issue|/ˈɪʃuː/|n.|议题；问题|This is an important issue.
side|/saɪd/|n.|边；侧面|Sit by my side.
kind|/kaɪnd/|n./adj.|种类；友善的|Be kind to others.
head|/hed/|n.|头|My head hurts a little.
house|/haʊs/|n.|房子|Their house is by the river.
service|/ˈsɜːrvɪs/|n.|服务|The service here is great.
friend|/frend/|n.|朋友|He is my best friend.
father|/ˈfɑːðər/|n.|父亲|My father is a doctor.
power|/ˈpaʊər/|n.|力量；权力|Knowledge is power.
hour|/aʊər/|n.|小时|Wait for an hour.
game|/ɡeɪm/|n.|游戏；比赛|We won the game.
line|/laɪn/|n.|线；排队|Stand in line, please.
end|/end/|n.|结束|This is the end of the story.
member|/ˈmembər/|n.|成员|She is a member of the club.
law|/lɔː/|n.|法律|We must obey the law.
car|/kɑːr/|n.|汽车|My car is blue.
city|/ˈsɪti/|n.|城市|Beijing is a big city.
community|/kəˈmjuːnəti/|n.|社区|Our community is friendly.
name|/neɪm/|n.|名字|What is your name?
team|/tiːm/|n.|团队|Our team works together.
minute|/ˈmɪnɪt/|n.|分钟|Wait a minute.
idea|/aɪˈdiːə/|n.|想法|That is a great idea.
kid|/kɪd/|n.|小孩|The kid is laughing.
body|/ˈbɑːdi/|n.|身体|Exercise keeps your body strong.
information|/ˌɪnfərˈmeɪʃn/|n.|信息|I need more information.
back|/bæk/|n./adv.|背；回来|Come back soon.
parent|/ˈperənt/|n.|父母|Every parent loves their child.
face|/feɪs/|n.|脸|Wash your face.
others|/ˈʌðərz/|pron.|其他人|Help others when you can.
level|/ˈlevl/|n.|水平；等级|Your level is improving.
office|/ˈɔːfɪs/|n.|办公室|She works in an office.
door|/dɔːr/|n.|门|Please close the door.
health|/helθ/|n.|健康|Health comes first.
person|/ˈpɜːrsn/|n.|人|He is a kind person.
art|/ɑːrt/|n.|艺术|I love art.
war|/wɔːr/|n.|战争|War brings pain.
history|/ˈhɪstri/|n.|历史|History teaches us lessons.
party|/ˈpɑːrti/|n.|聚会；政党|We had a party yesterday.
result|/rɪˈzʌlt/|n.|结果|The result is good.
change|/tʃeɪndʒ/|n./v.|变化；改变|Change is normal.
morning|/ˈmɔːrnɪŋ/|n.|早晨|Good morning.
reason|/ˈriːzn/|n.|原因|Tell me the reason.
research|/rɪˈsɜːrtʃ/|n.|研究|Research takes time.
girl|/ɡɜːrl/|n.|女孩|The girl sings well.
boy|/bɔɪ/|n.|男孩|The boy runs fast.
moment|/ˈmoʊmənt/|n.|时刻|Wait a moment.
air|/er/|n.|空气|Fresh air is good for you.
teacher|/ˈtiːtʃər/|n.|老师|Our teacher is patient.
force|/fɔːrs/|n.|力量|Use force with care.
education|/ˌedʒuˈkeɪʃn/|n.|教育|Education changes lives.
foot|/fʊt/|n.|脚|My foot hurts.
food|/fuːd/|n.|食物|This food tastes great.
''';

List<AiWord> aiTrialWords() => [
  for (final line in _trialRaw.trim().split('\n'))
    if (line.trim().isNotEmpty)
      () {
        final parts = line.split('|');
        return AiWord(
          word: parts[0],
          phonetic: parts[1],
          pos: parts[2],
          meaning: parts[3],
          example: parts[4],
          tags: const ['trial'],
        );
      }(),
];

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
    // A record seeded outside FSRS (a wrong word queued from a test, a
    // custom word) can carry reps without stability; recall math on a
    // zero stability divides by it and yields Infinity, so seed it as
    // a first review instead.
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

/// 英语星图背单词权益（服务端契约 GET ai/vocab/entitlement）：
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

/// 话题旋臂：有 topic 按话题分臂；无 topic 按首字母分组兜底。
String aiStarArmOf(AiWord word) {
  if (word.topic.trim().isNotEmpty) return word.topic.trim();
  final first = word.word.isEmpty ? '#' : word.word[0].toUpperCase();
  return RegExp(r'[A-Z]').hasMatch(first) ? first : '#';
}

/// 确定性星图布局：每条旋臂是一条对数螺线，词沿臂由内向外排，
/// 同一词书每次打开位置一致。返回星点与旋臂名（按臂内词数降序）。
({List<AiStarPoint> stars, List<String> arms}) aiStarLayout(
  List<AiWord> words,
) {
  final byArm = <String, List<AiWord>>{};
  for (final word in words) {
    byArm.putIfAbsent(aiStarArmOf(word), () => []).add(word);
  }
  final arms = byArm.keys.toList()
    ..sort((a, b) {
      final byCount = byArm[b]!.length.compareTo(byArm[a]!.length);
      return byCount != 0 ? byCount : a.compareTo(b);
    });
  final stars = <AiStarPoint>[];
  for (var armIndex = 0; armIndex < arms.length; armIndex++) {
    final arm = arms[armIndex];
    final members = [...byArm[arm]!]
      ..sort((a, b) => a.word.toLowerCase().compareTo(b.word.toLowerCase()));
    final baseAngle = arms.isEmpty ? 0.0 : armIndex * 2 * math.pi / arms.length;
    for (var i = 0; i < members.length; i++) {
      final word = members[i];
      final t = members.length <= 1 ? 0.5 : i / (members.length - 1);
      final radius = 0.14 + 0.8 * math.pow(t, 0.72).toDouble();
      final jitter =
          ((word.word.toLowerCase().hashCode & 0xffff) / 0xffff - 0.5) * 0.05;
      final angle = baseAngle + t * 1.9 + jitter;
      stars.add(
        AiStarPoint(
          word: word,
          x: radius * math.cos(angle),
          y: radius * math.sin(angle) * 0.82,
          arm: arm,
        ),
      );
    }
  }
  return (stars: stars, arms: arms);
}

enum AiQuestionType { meaningToWord, fillSentence, listening, spelling }

extension AiQuestionTypeLabel on AiQuestionType {
  String get label => switch (this) {
    AiQuestionType.meaningToWord => '看义选词',
    AiQuestionType.fillSentence => '看图补句',
    AiQuestionType.listening => '听音辨词',
    AiQuestionType.spelling => '拼写',
  };
}

AiQuestionType aiQuestionTypeAt(int position, AiWord word) {
  final type = AiQuestionType.values[position.abs() % 4];
  if (type == AiQuestionType.fillSentence && word.example.trim().isEmpty) {
    return AiQuestionType.meaningToWord;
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
