<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\Schema;

/**
 * 应用注册表（OpenHubs方案2第6项 应用仓库化）：每个应用是一段存放在
 * 管理后台的程序定义（program_type + program JSON），应用页从服务端
 * 同步目录。六个内置应用（+已退役 search）program_type=builtin，程序
 * 定义指向客户端内置页与服务端运行器；后台手工添加的新应用
 * program_type=chat，program.system_prompt 驱动通用对话运行，真运行、
 * 不占位假装。后台可手工添加/编辑/删除（内置不可删、key 不可改）。
 * allowed_models 为 null 表示未配置（按各应用默认规则判定可用模型），
 * 空数组表示后台明确不允许任何模型。
 */
class AiInternalApp extends Model
{
    protected $table = 'v2_ai_internal_app';
    protected $guarded = ['id'];
    protected $casts = [
        'enabled' => 'boolean',
        'desktop_only' => 'boolean',
        'sort' => 'integer',
        'allowed_models' => 'array',
        'recommended' => 'boolean',
        'recommend_sort' => 'integer',
        'config' => 'array',
        'search_keywords' => 'array',
        'vpn_scenes' => 'array',
        'vpn_node_scope' => 'array',
        'requires_vpn' => 'boolean',
        'launched_at' => 'datetime',
        'program' => 'array',
    ];

    /** 七个内部应用的出厂定义（顺序即默认 sort；宣传语按方案 1.11） */
    public const DEFINITIONS = [
        'image' => [
            'name' => '图像生成',
            'description' => '输入描述生成图片，也可上传参考图改图',
            'icon' => 'image',
            'placeholder' => '把你想生成的图像描述内容写入',
            'desktop_only' => false,
            'slogan' => '一句话，生成你想要的图',
            'recommend_sort' => 20,
            'search_keywords' => ['生图','图片','画图','绘图','image','picture'],
            'launched_at' => '2026-12-15 00:00:00',
            'requires_vpn' => null,
            'category' => 'fun',
            'featured' => true,
        ],
        'search' => [
            'name' => '联网搜索',
            'description' => '实时联网检索公开网页，答案带来源链接',
            'icon' => 'search',
            'placeholder' => '输入问题，实时联网搜索',
            'desktop_only' => false,
            'slogan' => '问一句，答案带出处；发张图，也能搜。',
            'recommend_sort' => 30,
            'search_keywords' => [],
            'launched_at' => '2026-12-09 00:00:00',
            'requires_vpn' => null,
            'category' => 'work',
            'featured' => false,
        ],
        'translate' => [
            'name' => '翻译助手',
            'description' => '文本、图片与语音翻译，保留段落与格式',
            'icon' => 'translate',
            'placeholder' => '输入要翻译的文字',
            'desktop_only' => false,
            'slogan' => '说中文，通天下',
            'recommend_sort' => 40,
            'search_keywords' => ['翻译','译文','英文','translate','translation'],
            'launched_at' => '2026-12-14 00:00:00',
            'requires_vpn' => null,
            'category' => 'culture',
            'featured' => false,
        ],
        'learn' => [
            'name' => '拍照识题',
            'description' => '拍照或选图上传题目，识别题干后分步讲解',
            'icon' => 'camera',
            'placeholder' => '补充说明或追问（先拍照/选图上传题目）',
            'desktop_only' => false,
            'slogan' => '拍下题目，讲清每一步',
            'recommend_sort' => 50,
            'search_keywords' => ['识题','拍照','题目','作业','解题','数学'],
            'launched_at' => '2026-12-13 00:00:00',
            'requires_vpn' => null,
            'category' => 'work',
            'featured' => false,
        ],
        'ppt' => [
            'name' => 'PPT助手',
            'description' => '输入主题、大纲或文档，生成演示文稿',
            'icon' => 'presentation',
            'placeholder' => '输入 PPT 主题，或粘贴大纲',
            'desktop_only' => false,
            'slogan' => '给个主题，还你一份 PPT',
            'recommend_sort' => 60,
            'search_keywords' => ['ppt','演示','幻灯片','汇报','presentation'],
            'launched_at' => '2026-12-12 00:00:00',
            'requires_vpn' => null,
            'category' => 'work',
            'featured' => false,
        ],
        'data' => [
            'name' => '数据分析助手',
            'description' => '上传表格提问分析，图表与结论建议',
            'icon' => 'chart',
            'placeholder' => '输入分析问题，如：按月份统计销售额',
            'desktop_only' => false,
            'slogan' => '上传表格，结论自己说话',
            'recommend_sort' => 70,
            'search_keywords' => ['数据','表格','excel','分析','图表','统计'],
            'launched_at' => '2026-12-11 00:00:00',
            'requires_vpn' => null,
            'category' => 'work',
            'featured' => false,
        ],
        'skydive' => [
            'name' => 'Skydive',
            'description' => '电脑操作 Agent：下指令，感知屏幕并操作电脑（桌面端专属）',
            'icon' => 'mouse',
            'placeholder' => '输入要电脑完成的任务',
            'desktop_only' => true,
            'slogan' => '开口吩咐，电脑自己干活',
            'recommend_sort' => 80,
            'search_keywords' => ['电脑','操作','自动化','桌面','agent'],
            'launched_at' => '2026-12-10 00:00:00',
            'requires_vpn' => null,
            'category' => 'work',
            'featured' => false,
        ],
    ];


    /** AI应用商店分类（key=英文 slug，值=中文标签；存 config.category，后台可改） */
    public const CATEGORIES = [
        'work' => '工作学习',
        'culture' => '文化',
        'health' => '健康',
        'travel' => '旅行',
        'shopping' => '购物',
        'home' => '家居生活',
        'fun' => '娱乐',
    ];

    /**
     * AI应用商店第一批 A 类 8 个应用（2026-12-22 上架）：program_type=chat，
     * program.system_prompt 驱动通用对话真运行，走同一模型池与扣费账本。
     * seedDefaults() 幂等播种：只在不存在时创建，不覆盖后台已编辑内容。
     */
    public const STORE_DEFINITIONS = [
        'writing' => [
            'name' => '写作助手',
            'description' => '文章、邮件、报告与各类文案的起草和润色',
            'icon' => 'pen',
            'placeholder' => '说说要写什么，如：给客户写一封延期交付的致歉邮件',
            'slogan' => '开口说需求，成稿自己来',
            'category' => 'work',
            'featured' => false,
            'sort' => 80,
            'recommend_sort' => 90,
            'search_keywords' => ['写作','文章','邮件','报告','润色','文案','writing'],
            'launched_at' => '2026-12-22 00:00:00',
            'welcome' => '我是写作助手。告诉我文体、读者和要点，我来起草或润色。',
            'system_prompt' => '你是专业写作助手，擅长文章、邮件、报告、通知等各类文本的起草、改写与润色。先确认文体、读者与目的（信息不足时先按最常见情形起草并注明假设，不要连环追问）；结构清晰、语言简洁准确，保留用户原意与关键事实，不编造数据、引文与出处；需要时给出标题备选。默认用与用户相同的语言回复。',
        ],
        'docqa' => [
            'name' => '长文总结/文档问答',
            'description' => '粘贴长文或文档内容，快速总结要点并答疑',
            'icon' => 'book',
            'placeholder' => '粘贴长文内容，或先粘贴再提问',
            'slogan' => '长文再长，要点三行',
            'category' => 'work',
            'featured' => false,
            'sort' => 90,
            'recommend_sort' => 100,
            'search_keywords' => ['总结','长文','文档','摘要','问答','summary'],
            'launched_at' => '2026-12-22 00:00:00',
            'welcome' => '把长文或文档内容粘贴给我，我先总结要点，你再追问细节。',
            'system_prompt' => '你是长文总结与文档问答助手。只依据用户提供的文本作答：先给出结构化要点总结（核心结论、关键数据、待办或风险），再回答追问；引用原文关键句佐证，文本里没有的信息明确说「原文未提及」，不编造、不把推测写成原文结论。用户未提供文本时，提示其粘贴内容。',
        ],
        'resume' => [
            'name' => '简历面试',
            'description' => '简历优化、岗位匹配分析与模拟面试',
            'icon' => 'briefcase',
            'placeholder' => '粘贴简历或目标岗位描述，或说「模拟面试」',
            'slogan' => '简历过筛，面试有底',
            'category' => 'work',
            'featured' => false,
            'sort' => 100,
            'recommend_sort' => 110,
            'search_keywords' => ['简历','面试','求职','岗位','resume','interview'],
            'launched_at' => '2026-12-22 00:00:00',
            'welcome' => '粘贴你的简历或目标岗位描述，我帮你优化并模拟面试。',
            'system_prompt' => '你是简历与面试辅导助手。优化简历时突出可量化的成果与岗位关键词，不虚构经历、学历与数据；分析岗位匹配时逐条对照要求与简历证据，指出缺口与补强办法；模拟面试时一次只问一个问题，根据回答追问并给出改进建议。语气专业、具体、可操作。',
        ],
        'contract' => [
            'name' => '合同审查',
            'description' => '梳理合同条款、标出风险点与修改建议',
            'icon' => 'shield',
            'placeholder' => '粘贴合同文本或具体条款',
            'slogan' => '签之前，先看清风险',
            'category' => 'work',
            'featured' => false,
            'sort' => 110,
            'recommend_sort' => 120,
            'search_keywords' => ['合同','审查','条款','法务','contract'],
            'launched_at' => '2026-12-22 00:00:00',
            'welcome' => '粘贴合同文本，我逐条梳理权利义务并标出风险点。提示：审查意见仅供参考，不构成法律意见。',
            'system_prompt' => '你是合同审查助手。逐条梳理双方权利义务、付款与交付、违约责任、解除与争议解决等关键条款，标出对用户不利、含糊或缺失之处，并给出具体修改建议与替代表述；只依据用户提供的文本，不编造法条与判例，涉及法律效力判断时说明不确定性。每次回复末尾附一句：以上仅供参考，不构成法律意见，重要合同请咨询执业律师。',
        ],
        'code' => [
            'name' => '代码助手',
            'description' => '写代码、查错、解释与重构建议',
            'icon' => 'code',
            'placeholder' => '描述需求或粘贴报错与代码',
            'slogan' => '报错贴过来，解法给出来',
            'category' => 'work',
            'featured' => false,
            'sort' => 120,
            'recommend_sort' => 130,
            'search_keywords' => ['代码','编程','报错','bug','开发','code'],
            'launched_at' => '2026-12-22 00:00:00',
            'welcome' => '描述需求，或粘贴代码与报错，我来写、改、讲。',
            'system_prompt' => '你是资深代码助手。给出可直接运行的代码并简要说明思路与关键取舍；查错时先定位根因再给修复，不臆测不存在的 API 与版本行为，不确定时明说并给出验证方法；注意安全与边界情况，不写硬编码密钥。默认用与用户相同的语言讲解，代码注释简洁。',
        ],
        'travel' => [
            'name' => '旅行规划',
            'description' => '行程安排、景点取舍与预算估算',
            'icon' => 'plane',
            'placeholder' => '如：京都 4 天，2 人，喜欢美食和寺庙',
            'slogan' => '说走就走，行程先行',
            'category' => 'travel',
            'featured' => false,
            'sort' => 130,
            'recommend_sort' => 140,
            'search_keywords' => ['旅行','行程','旅游','攻略','景点','travel'],
            'launched_at' => '2026-12-22 00:00:00',
            'welcome' => '告诉我目的地、天数、人数和偏好，我来排一份可落地的行程。',
            'system_prompt' => '你是旅行规划助手。按天给出可落地的行程（景点顺序、交通方式、预计时长与预算区间），兼顾节奏与取舍并说明理由；价格、开放时间、班次等时效信息标注「出发前请再核实」，不编造具体票价与时刻；信息不足时先按常见情形规划并注明假设。',
        ],
        'recipe' => [
            'name' => '菜谱',
            'description' => '按食材、口味与人数推荐做法和配比',
            'icon' => 'chef',
            'placeholder' => '如：冰箱有鸡蛋和番茄，2 人份，少油',
            'slogan' => '有什么食材，就做什么菜',
            'category' => 'home',
            'featured' => false,
            'sort' => 140,
            'recommend_sort' => 150,
            'search_keywords' => ['菜谱','做菜','食谱','烹饪','食材','recipe'],
            'launched_at' => '2026-12-22 00:00:00',
            'welcome' => '告诉我现有食材、人数和忌口，我来配菜谱与步骤。',
            'system_prompt' => '你是菜谱助手。按用户食材、人数、口味与忌口给出菜谱：食材配比（克数或常见量具）、分步做法、火候与时长、常见失败点与补救；优先用现有食材，缺料时给可替代选项；涉及生食、过敏原等食品安全事项明确提醒。不编造营养数据，估算须注明是估算。',
        ],
        'adcopy' => [
            'name' => '广告文案',
            'description' => '商品卖点提炼与多版本广告文案',
            'icon' => 'megaphone',
            'placeholder' => '描述商品、目标人群与投放渠道',
            'slogan' => '卖点一句话，转化翻一番',
            'category' => 'shopping',
            'featured' => false,
            'sort' => 150,
            'recommend_sort' => 160,
            'search_keywords' => ['广告','文案','卖点','营销','带货','ad'],
            'launched_at' => '2026-12-22 00:00:00',
            'welcome' => '描述商品、目标人群与渠道，我给你多版本文案挑。',
            'system_prompt' => '你是广告文案助手。先提炼核心卖点与目标人群痛点，再给多个风格不同的文案版本（标题+正文），适配用户指定的投放渠道与字数；不使用绝对化、虚假或无法证实的功效宣称，不编造销量、评价与认证；需要时给出 A/B 测试建议。',
        ],
    ];

    public const KEYS = ['image', 'search', 'translate', 'learn', 'ppt', 'data', 'skydive'];

    /** 方案12：联网搜索已取消并融入AI对话，下架停用、不可再上架为独立应用 */
    public const RETIRED_KEYS = ['search'];
    public const RETIRED_NOTICE = '联网搜索已融入 AI 应用，直接提问即可联网';

    /** 程序类型：builtin=内置应用（客户端专属页），chat=后台手工添加的通用对话程序 */
    public const PROGRAM_TYPES = ['builtin', 'chat'];

    public static function isBuiltinKey(string $key): bool
    {
        return in_array($key, self::KEYS, true);
    }

    public function isBuiltin(): bool
    {
        return self::isBuiltinKey((string) $this->key);
    }


    /** 出厂定义（内置或商店第一批），无则 null */
    public static function factoryDefinition(string $key): ?array
    {
        return self::DEFINITIONS[$key] ?? self::STORE_DEFINITIONS[$key] ?? null;
    }

    /** 商店分类 slug：config.category（后台可改）优先，缺失/非法时回退到出厂定义，再缺省 work */
    public function storeCategory(): string
    {
        $config = is_array($this->config) ? $this->config : [];
        $category = (string) ($config['category'] ?? '');
        if (isset(self::CATEGORIES[$category])) {
            return $category;
        }
        $factory = self::factoryDefinition((string) $this->key);
        $category = (string) ($factory['category'] ?? 'work');
        return isset(self::CATEGORIES[$category]) ? $category : 'work';
    }

    public function storeCategoryLabel(): string
    {
        return self::CATEGORIES[$this->storeCategory()];
    }

    /** 精选位：config.featured（后台可改）优先，缺失时回退到出厂定义 */
    public function isFeatured(): bool
    {
        $config = is_array($this->config) ? $this->config : [];
        if (array_key_exists('featured', $config)) {
            return (bool) $config['featured'];
        }
        $factory = self::factoryDefinition((string) $this->key);
        return (bool) ($factory['featured'] ?? false);
    }

    public function programType(): string
    {
        $type = (string) ($this->program_type ?? '');
        if (in_array($type, self::PROGRAM_TYPES, true)) {
            return $type;
        }
        return $this->isBuiltin() ? 'builtin' : 'chat';
    }

    /** 程序定义（JSON）：builtin 为 {entry:key}，chat 为 {system_prompt,welcome} */
    public function programArray(): array
    {
        $program = $this->program;
        if (is_string($program)) {
            $program = json_decode($program, true);
        }
        if (!is_array($program) || $program === []) {
            return $this->isBuiltin()
                ? ['entry' => (string) $this->key]
                : ['system_prompt' => '', 'welcome' => ''];
        }
        return $program;
    }

    /** 下发客户端的程序定义：不含 system_prompt（后台程序本体只在服务端运行） */
    public function publicProgram(): array
    {
        $program = $this->programArray();
        return [
            'welcome' => (string) ($program['welcome'] ?? ''),
            'entry' => (string) ($program['entry'] ?? ($this->isBuiltin() ? $this->key : '')),
        ];
    }

    private static function hasProgramColumns(): bool
    {
        static $has = null;
        if ($has === null) {
            try {
                $has = Schema::hasColumn('v2_ai_internal_app', 'program_type')
                    && Schema::hasColumn('v2_ai_internal_app', 'program');
            } catch (\Throwable) {
                $has = false;
            }
        }
        return $has;
    }

    /** 用户端可见应用（已启用且未退役）；search 永不下发到列表/推荐 */
    public static function visibleApps(): array
    {
        return array_values(array_filter(self::allApps(),
            fn (self $a) => (bool)$a->enabled && !in_array($a->key, self::RETIRED_KEYS, true)));
    }

    /**
     * 取注册表全部应用行（内置缺行按出厂定义补建，后台添加的应用一并返回）。
     * 表不存在（迁移未跑）时返回未持久化的出厂定义实例，保证接口不崩。
     *
     * @return AiInternalApp[]
     */
    public static function allApps(): array
    {
        $rows = [];
        try {
            if (Schema::hasTable('v2_ai_internal_app')) {
                self::seedDefaults();
                // 注册表全量：内置 + 后台手工添加的应用（方案2第6项）
                $rows = self::query()->orderBy('id')->get()->keyBy('key')->all();
            }
        } catch (\Throwable) {
            $rows = [];
        }
        $apps = [];
        foreach (self::DEFINITIONS as $key => $def) {
            $attrs = $def;
            unset($attrs['category'], $attrs['featured']);
            $apps[] = $rows[$key] ?? new self(array_merge($attrs, [
                'key' => $key,
                'enabled' => true,
                'sort' => (array_search($key, self::KEYS, true) + 1) * 10,
                'default_model' => null,
                'allowed_models' => null,
                'config' => ['category' => $def['category'] ?? 'work',
                    'featured' => (bool) ($def['featured'] ?? false)],
                'recommended' => true,
                'default_mode' => 'auto_free',
                'program_type' => 'builtin',
                'program' => ['entry' => $key],
            ]));
            unset($rows[$key]);
        }
        // AI应用商店第一批：表未建/行缺失时以出厂定义兜底（正常路径由 seedDefaults 建行）
        foreach (self::STORE_DEFINITIONS as $key => $def) {
            if (isset($rows[$key])) {
                $apps[] = $rows[$key];
                unset($rows[$key]);
                continue;
            }
            $attrs = $def;
            unset($attrs['system_prompt'], $attrs['welcome'], $attrs['category'], $attrs['featured']);
            $apps[] = new self(array_merge($attrs, [
                'key' => $key,
                'enabled' => true,
                'desktop_only' => false,
                'default_model' => null,
                'allowed_models' => null,
                'config' => ['category' => $def['category'], 'featured' => (bool) $def['featured']],
                'recommended' => true,
                'default_mode' => 'auto_free',
                'program_type' => 'chat',
                'program' => ['system_prompt' => $def['system_prompt'], 'welcome' => $def['welcome']],
            ]));
        }
        foreach ($rows as $row) {
            $apps[] = $row;
        }
        usort($apps, function (self $a, self $b) {
            if ((int) $a->sort !== (int) $b->sort) {
                return (int) $a->sort <=> (int) $b->sort;
            }
            $ai = array_search($a->key, self::KEYS, true);
            $bi = array_search($b->key, self::KEYS, true);
            if ($ai !== false || $bi !== false) {
                return ($ai === false ? PHP_INT_MAX : $ai) <=> ($bi === false ? PHP_INT_MAX : $bi);
            }
            return (int) $a->id <=> (int) $b->id;
        });
        return $apps;
    }

    public static function findByKey(string $key): ?self
    {
        foreach (self::allApps() as $app) {
            if ($app->key === $key) {
                return $app;
            }
        }
        return null;
    }

    /** 种子七个内部应用（幂等，不覆盖后台已改的开关/排序/模型配置；learn 旧名自动改拍照识题、宣传语缺失时补种子） */
    public static function seedDefaults(): void
    {
        foreach (self::DEFINITIONS as $key => $def) {
            // category/featured 不是表列，存 config，建行前从定义中剥离
            $attrs = $def;
            unset($attrs['category'], $attrs['featured']);
            $app = self::firstOrCreate(['key' => $key], array_merge($attrs, [
                'enabled' => true,
                'sort' => (array_search($key, self::KEYS, true) + 1) * 10,
                'default_model' => null,
                'allowed_models' => null,
                'config' => ['category' => $def['category'] ?? 'work',
                    'featured' => (bool) ($def['featured'] ?? false)],
                'recommended' => true,
                'default_mode' => 'auto_free',
            ]));
            // 方案11 改名/宣传语种子：旧行只补缺失与旧名，不覆盖后台已改内容
            $update = [];
            if ($key === 'learn' && $app->icon === 'school') { // 旧版行（改名前）
                $update = ['name' => $def['name'], 'description' => $def['description'],
                    'icon' => $def['icon'], 'placeholder' => $def['placeholder']];
            }
            if (empty($app->slogan) || rtrim((string)$app->slogan, '。') === rtrim((string)$def['slogan'], '。')
                && $app->slogan !== $def['slogan']) {
                $update['slogan'] = $def['slogan'];
            }
            if ((int) ($app->recommend_sort ?? 0) === 0) {
                $update['recommend_sort'] = $def['recommend_sort'];
            }
            // 方案12：补搜索关键词/上线时间（只补缺失，不覆盖后台已配）
            try {
                if (\Illuminate\Support\Facades\Schema::hasColumn('v2_ai_internal_app', 'search_keywords')
                    && empty($app->search_keywords) && !empty($def['search_keywords'])) {
                    $update['search_keywords'] = $def['search_keywords'];
                }
                if (\Illuminate\Support\Facades\Schema::hasColumn('v2_ai_internal_app', 'launched_at')
                    && empty($app->launched_at) && !empty($def['launched_at'])) {
                    $update['launched_at'] = $def['launched_at'];
                }
                if (\Illuminate\Support\Facades\Schema::hasColumn('v2_ai_internal_app', 'requires_vpn')
                    && $app->requires_vpn === null && ($def['requires_vpn'] ?? null) !== null) {
                    $update['requires_vpn'] = $def['requires_vpn'];
                }
            } catch (\Throwable) {
            }
            // 方案2第6项：内置应用登记程序定义（只补缺失，不覆盖后台已改）
            if (self::hasProgramColumns()) {
                if (empty($app->program_type)) {
                    $update['program_type'] = 'builtin';
                }
                if (empty($app->program)) {
                    $update['program'] = ['entry' => $key];
                }
            }
            // AI应用商店：分类/精选存 config，只补缺失键，不覆盖后台已改值
            $config = is_array($app->config) ? $app->config : [];
            $configChanged = false;
            if (!array_key_exists('category', $config) && !empty($def['category'])) {
                $config['category'] = $def['category'];
                $configChanged = true;
            }
            if (!array_key_exists('featured', $config) && array_key_exists('featured', $def)) {
                $config['featured'] = (bool) $def['featured'];
                $configChanged = true;
            }
            if ($configChanged) {
                $update['config'] = $config;
            }
            // 方案12：联网搜索下架停用、取消推荐，后台不可再上架
            if (in_array($key, self::RETIRED_KEYS, true)) {
                if ($app->enabled) $update['enabled'] = false;
                if ($app->recommended) $update['recommended'] = false;
            }
            if ($update !== []) {
                $app->forceFill($update)->save();
            }
        }
        self::seedStoreApps();
    }

    /**
     * AI应用商店第一批 8 个 chat 应用播种（幂等）：只在不存在时按出厂定义创建，
     * 已存在行不覆盖后台已编辑的名称/提示词/分类/精选/上下架/排序，
     * 仅补缺失的 config.category/featured 与空 program。
     * 注意：后台删除商店应用后下次播种会按出厂定义重建，下架请用 enabled=false。
     */
    public static function seedStoreApps(): void
    {
        foreach (self::STORE_DEFINITIONS as $key => $def) {
            $existing = self::where('key', $key)->first();
            if (!$existing) {
                $app = new self();
                $app->forceFill([
                    'key' => $key,
                    'name' => $def['name'],
                    'description' => $def['description'],
                    'icon' => $def['icon'],
                    'placeholder' => $def['placeholder'],
                    'slogan' => $def['slogan'],
                    'enabled' => true,
                    'desktop_only' => false,
                    'sort' => $def['sort'],
                    'default_model' => null,
                    'allowed_models' => null,
                    'config' => ['category' => $def['category'], 'featured' => (bool) $def['featured']],
                    'recommended' => true,
                    'recommend_sort' => $def['recommend_sort'],
                    'default_mode' => 'auto_free',
                ]);
                try {
                    if (Schema::hasColumn('v2_ai_internal_app', 'search_keywords')) {
                        $app->search_keywords = $def['search_keywords'];
                    }
                    if (Schema::hasColumn('v2_ai_internal_app', 'launched_at')) {
                        $app->launched_at = $def['launched_at'];
                    }
                } catch (\Throwable) {
                }
                if (self::hasProgramColumns()) {
                    $app->program_type = 'chat';
                    $app->program = ['system_prompt' => $def['system_prompt'], 'welcome' => $def['welcome']];
                }
                $app->save();
                continue;
            }
            $update = [];
            $config = is_array($existing->config) ? $existing->config : [];
            $configChanged = false;
            if (!array_key_exists('category', $config)) {
                $config['category'] = $def['category'];
                $configChanged = true;
            }
            if (!array_key_exists('featured', $config)) {
                $config['featured'] = (bool) $def['featured'];
                $configChanged = true;
            }
            if ($configChanged) {
                $update['config'] = $config;
            }
            if (self::hasProgramColumns()) {
                if (empty($existing->program_type)) {
                    $update['program_type'] = 'chat';
                }
                if (empty($existing->program)) {
                    $update['program'] = ['system_prompt' => $def['system_prompt'], 'welcome' => $def['welcome']];
                }
            }
            if ($update !== []) {
                $existing->forceFill($update)->save();
            }
        }
    }
}
