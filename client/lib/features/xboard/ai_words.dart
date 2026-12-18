import 'dart:math' as math;

/// 英语背单词纯逻辑（方案十一 1.12）：自有实现，交互参照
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
const aiWordBookFallback = <({String id, String name})>[
  (id: 'zk', name: '中考'),
  (id: 'gk', name: '高考'),
  (id: 'cet4', name: '四级'),
  (id: 'cet6', name: '六级'),
  (id: 'ky', name: '考研'),
  (id: 'ielts', name: '雅思'),
  (id: 'toefl', name: '托福'),
  (id: 'gre', name: 'GRE'),
  (id: 'daily', name: '日常高频'),
];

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
({String version, List<AiWord> words, List<String> deleted, bool hasUpdate})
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
    if (stability <= 0) return 0;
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
    if (progress.isNew) {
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
