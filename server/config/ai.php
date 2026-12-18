<?php

// 非密钥配置优先读后台 admin_setting（AI系统配置页保存），无保存值时回退环境变量。
// 启动早期（配置加载阶段）admin_setting 可能不可用，失败静默回退 env，不阻断启动。
$aiSetting = function (string $key, $default) {
    try {
        if (function_exists('admin_setting')) {
            $value = admin_setting($key);
            if ($value !== null && $value !== '') {
                return $value;
            }
        }
    } catch (\Throwable) {
    }
    return $default;
};

$aiAliases = $aiSetting('ai_aliases', null);
if (is_string($aiAliases)) {
    $decoded = json_decode($aiAliases, true);
    $aiAliases = is_array($decoded) ? $decoded : null;
}

$aiSceneModels = $aiSetting('ai_scene_models', null);
if (is_string($aiSceneModels)) {
    $decoded = json_decode($aiSceneModels, true);
    $aiSceneModels = is_array($decoded) ? $decoded : null;
}

// 方案五第14项「为你推荐」问题池：后台 ai_suggested_questions（JSON 数组，
// 元素为字符串或 {text, category}）整体覆盖；未配置时服务端用内置轮换池。
$aiSuggestedQuestions = $aiSetting('ai_suggested_questions', null);
if (is_string($aiSuggestedQuestions)) {
    $decoded = json_decode($aiSuggestedQuestions, true);
    $aiSuggestedQuestions = is_array($decoded) ? $decoded : null;
}

return [
    // OpenRouter 真实密钥仅从环境变量读取，绝不下发客户端、绝不进后台配置
    'openrouter_api_key' => env('OPENROUTER_API_KEY'),
    'openrouter_base_url' => $aiSetting('ai_openrouter_base_url', env('OPENROUTER_BASE_URL', 'https://openrouter.ai/api/v1')),
    // 模型榜单每日抓取源（Artificial Analysis 智能指数），后台 pricing_ranking_source_url 可覆盖
    'ranking_source_url' => env('AI_RANKING_SOURCE_URL', 'https://openrouter.ai/api/v1/rankings/benchmarks'),
    // 人民币内部结算汇率：1 credit 折合人民币元，含充值费用与安全余量，月初确定
    'cny_per_credit' => (float) $aiSetting('ai_cny_per_credit', env('AI_CNY_PER_CREDIT', 7.60)),
    // 全站月度 AI 成本熔断上限（人民币分），0 表示不限制
    'monthly_cap_cents' => (int) $aiSetting('ai_monthly_cap_cents', env('AI_MONTHLY_CAP_CENTS', 0)),
    // 对外展示的 AI 接口 Base URL
    'base_url' => $aiSetting('ai_base_url', env('AI_BASE_URL', 'https://aaa.getbesthubs.com/v1')),
    // 预留估算：请求未指定 max_tokens 时的保守输出上限
    'default_max_output_tokens' => (int) $aiSetting('ai_default_max_output_tokens', env('AI_DEFAULT_MAX_OUTPUT_TOKENS', 2048)),
    // 对话开关（v0.1.20 设计 8.2，后台 AI系统配置可改）：图片输入开/关、默认对话模型
    'chat_image_input_enabled' => filter_var($aiSetting('ai_chat_image_input_enabled', env('AI_CHAT_IMAGE_INPUT_ENABLED', true)), FILTER_VALIDATE_BOOLEAN),
    // 工具调用（v0.2.0 阶段2）：联网搜索走 OpenRouter web 插件、图片生成走
    // chat/completions + modalities=[image,text]。定价口径：上游 usage.cost
    // 实报优先（含插件费），无实报时按下面固定价兜底结算，均走 AI 额度账本。
    // 联网搜索上游约 $0.02/次（Exa 5 条），折人民币约 16 分；图片生成上游
    // 约 $0.04/张，折人民币约 35 分（汇率 cny_per_credit，含安全余量）。
    'web_search_enabled' => filter_var($aiSetting('ai_web_search_enabled', env('AI_WEB_SEARCH_ENABLED', true)), FILTER_VALIDATE_BOOLEAN),
    'web_search_price_cents' => (int) $aiSetting('ai_web_search_price_cents', env('AI_WEB_SEARCH_PRICE_CENTS', 16)),
    'image_generation_enabled' => filter_var($aiSetting('ai_image_generation_enabled', env('AI_IMAGE_GENERATION_ENABLED', true)), FILTER_VALIDATE_BOOLEAN),
    'image_model' => $aiSetting('ai_image_model', env('AI_IMAGE_MODEL', 'google/gemini-2.5-flash-image')),
    'image_price_cents' => (int) $aiSetting('ai_image_price_cents', env('AI_IMAGE_PRICE_CENTS', 35)),
    'image_reserve_cents' => (int) $aiSetting('ai_image_reserve_cents', env('AI_IMAGE_RESERVE_CENTS', 80)),
    'chat_default_model' => $aiSetting('ai_chat_default_model', env('AI_CHAT_DEFAULT_MODEL', 'besthubs/balanced')),
    'suggested_questions' => is_array($aiSuggestedQuestions) ? $aiSuggestedQuestions : null,
    // 模型价格未知时的默认预留（人民币分）
    'default_reserve_cents' => (int) $aiSetting('ai_default_reserve_cents', env('AI_DEFAULT_RESERVE_CENTS', 50)),
    // 稳定别名 -> 目录模型 ID（同步后按目录校验，目录缺失时别名不可用）
    'aliases' => array_merge([
        'besthubs/fast' => env('AI_ALIAS_FAST', 'openai/gpt-6-luna'),
        'besthubs/balanced' => env('AI_ALIAS_BALANCED', 'anthropic/claude-sonnet-5.5'),
        'besthubs/coding' => env('AI_ALIAS_CODING', 'anthropic/claude-sonnet-5.5'),
        'besthubs/flagship' => env('AI_ALIAS_FLAGSHIP', 'openai/gpt-6.2-sol'),
    ], is_array($aiAliases) ? $aiAliases : []),
    // 场景 -> 优先模型列表（模型 ID 或稳定别名，按顺序取目录中启用的第一个）；
    // 后台 AI系统配置可整体覆盖（ai_scene_models，JSON），客户端无映射时用内置启发式回退。
    // 一级类 5 个：general/streaming/social/work/ai；AI 应用下二级类 5 个：
    // ai.chatgpt/ai.claude/ai.muse/ai.gemini/ai.general；任务偏好 6 个：
    // task.chat/task.coding/task.translate/task.longform/task.writing/task.review。
    // 任务偏好只在 AI 应用内生效，且不改变“用哪个 AI”（同厂商内微调）。
    'scene_models' => is_array($aiSceneModels) ? $aiSceneModels : [
        'general' => ['besthubs/fast', 'besthubs/balanced'],
        'streaming' => ['besthubs/fast', 'besthubs/balanced'],
        'social' => ['besthubs/fast', 'besthubs/balanced'],
        'work' => ['besthubs/coding', 'besthubs/balanced'],
        'ai' => ['besthubs/balanced', 'besthubs/flagship'],
        'ai.chatgpt' => ['openai/gpt-6.2-sol', 'openai/gpt-6.1-terra', 'besthubs/flagship'],
        'ai.claude' => ['anthropic/claude-sonnet-5.5', 'anthropic/claude-opus-5.5', 'besthubs/balanced'],
        'ai.muse' => ['meta-llama/llama-4-maverick', 'meta-llama/llama-4-scout', 'besthubs/balanced'],
        'ai.gemini' => ['google/gemini-4-neon', 'google/gemini-4-hydrogen', 'besthubs/balanced'],
        'ai.general' => ['besthubs/balanced', 'besthubs/flagship'],
        'task.chat' => ['besthubs/fast', 'besthubs/balanced'],
        'task.coding' => ['besthubs/coding', 'anthropic/claude-sonnet-5.5'],
        'task.translate' => ['besthubs/fast', 'besthubs/balanced'],
        'task.longform' => ['besthubs/flagship', 'besthubs/balanced'],
        'task.writing' => ['besthubs/balanced', 'besthubs/flagship'],
        'task.review' => ['besthubs/coding', 'anthropic/claude-sonnet-5.5'],
    ],
];
