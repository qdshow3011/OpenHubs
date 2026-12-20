<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\Schema;

/**
 * 应用注册表（OpenHubs方案2第6项 应用仓库化）：每个应用是一段存放在
 * 管理后台的程序定义（program_type + program JSON），应用页从服务端
 * 同步目录。七个内置应用（+已退役 search）program_type=builtin，程序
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

    /** 八个内部应用的出厂定义（顺序即默认 sort；宣传语按方案 1.11，最新应用 words 推荐排最前） */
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
        ],
        'words' => [
            'name' => '雅思星图背单词',
            'description' => '19 个话题星团，一词一画，学会点亮一颗星；FSRS 复习与每日计划',
            'icon' => 'book',
            'placeholder' => '点星看词，或输入单词查词',
            'desktop_only' => false,
            'slogan' => '一词一画，点亮雅思星图',
            'recommend_sort' => 10,
            'search_keywords' => ['雅思','星图','背单词','英语','单词','词汇','IELTS','vocabulary'],
            'launched_at' => '2026-12-16 00:00:00',
            'requires_vpn' => false,
        ],
    ];

    public const KEYS = ['image', 'search', 'translate', 'learn', 'ppt', 'data', 'skydive', 'words'];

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
            $apps[] = $rows[$key] ?? new self(array_merge($def, [
                'key' => $key,
                'enabled' => true,
                'sort' => (array_search($key, self::KEYS, true) + 1) * 10,
                'default_model' => null,
                'allowed_models' => null,
                'config' => [],
                'recommended' => true,
                'default_mode' => 'auto_free',
                'program_type' => 'builtin',
                'program' => ['entry' => $key],
            ]));
            unset($rows[$key]);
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

    /** 种子八个内部应用（幂等，不覆盖后台已改的开关/排序/模型配置；learn 旧名自动改拍照识题、宣传语缺失时补种子） */
    public static function seedDefaults(): void
    {
        foreach (self::DEFINITIONS as $key => $def) {
            $app = self::firstOrCreate(['key' => $key], array_merge($def, [
                'enabled' => true,
                'sort' => (array_search($key, self::KEYS, true) + 1) * 10,
                'default_model' => null,
                'allowed_models' => null,
                'config' => $key === 'words' ? [
                    'daily_new_min' => 5, 'daily_new_max' => 100, 'daily_new_default' => 20,
                    'fsrs_target_retention' => 0.9, 'ai_enabled' => true, 'reminder_enabled' => true,
                ] : [],
                'recommended' => true,
                'default_mode' => 'auto_free',
            ]));
            // 方案11 改名/宣传语种子：旧行只补缺失与旧名，不覆盖后台已改内容
            $update = [];
            if ($key === 'learn' && $app->icon === 'school') { // 旧版行（改名前）
                $update = ['name' => $def['name'], 'description' => $def['description'],
                    'icon' => $def['icon'], 'placeholder' => $def['placeholder']];
            }
            // 雅思星图重做：旧背单词行改名并换入口文案，不覆盖后台
            // 已改成其他名称的行。
            if ($key === 'words' && in_array($app->name, ['英语背单词', '英语星图背单词'], true)) {
                $update = array_merge($update, [
                    'name' => $def['name'],
                    'description' => $def['description'],
                    'placeholder' => $def['placeholder'],
                    'slogan' => $def['slogan'],
                ]);
                try {
                    if (\Illuminate\Support\Facades\Schema::hasColumn('v2_ai_internal_app', 'search_keywords')) {
                        $update['search_keywords'] = $def['search_keywords'];
                    }
                } catch (\Throwable) {
                }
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
            // 方案12：联网搜索下架停用、取消推荐，后台不可再上架
            if (in_array($key, self::RETIRED_KEYS, true)) {
                if ($app->enabled) $update['enabled'] = false;
                if ($app->recommended) $update['recommended'] = false;
            }
            if ($update !== []) {
                $app->forceFill($update)->save();
            }
        }
    }
}
