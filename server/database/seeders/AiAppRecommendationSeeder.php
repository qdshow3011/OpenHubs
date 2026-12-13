<?php

namespace Database\Seeders;

use App\Models\AiAppRecommendation;
use Illuminate\Database\Seeder;

/**
 * 应用推荐首批九个（v0.1.20 设计 3.4，用户已确认清单）。
 * 下载地址均为各应用官方商店/官网地址，管理后台“应用推荐管理”可增删改，
 * 保存后客户端与个人中心下发即生效、不用出包。重复执行按 slug 更新，不产生重复行，
 * 且不覆盖管理员已改过的字段之外的启停状态（enabled 不在更新列内）。
 */
class AiAppRecommendationSeeder extends Seeder
{
    public static function catalog(): array
    {
        return [
            [
                'slug' => 'chatgpt', 'name' => 'ChatGPT', 'company' => 'OpenAI',
                'tagline' => '通用对话与写作、编程助手，生态最全',
                'ios_url' => 'https://apps.apple.com/app/chatgpt/id6448311069',
                'android_url' => 'https://play.google.com/store/apps/details?id=com.openai.chatgpt',
                'windows_url' => 'https://apps.microsoft.com/detail/9nt1r1c2hh7j',
                'macos_url' => 'https://openai.com/chatgpt/download/',
                'web_url' => 'https://chatgpt.com',
                'region_note' => 'iOS 需境外 Apple ID 下载；Android 需 Google Play；国内网络需加速',
                'scene_key' => 'ai.chatgpt', 'sort' => 10,
            ],
            [
                'slug' => 'claude', 'name' => 'Claude', 'company' => 'Anthropic',
                'tagline' => '长文写作与编程见长，回答克制严谨',
                'ios_url' => 'https://apps.apple.com/app/claude-by-anthropic/id6473753684',
                'android_url' => 'https://play.google.com/store/apps/details?id=com.anthropic.claude',
                'windows_url' => 'https://claude.ai/download',
                'macos_url' => 'https://claude.ai/download',
                'web_url' => 'https://claude.ai',
                'region_note' => 'iOS 需境外 Apple ID 下载；Android 需 Google Play；国内网络需加速',
                'scene_key' => 'ai.claude', 'sort' => 20,
            ],
            [
                'slug' => 'gemini', 'name' => 'Gemini', 'company' => 'Google',
                'tagline' => '与 Google 生态打通，多模态与长上下文强',
                'ios_url' => 'https://apps.apple.com/app/google-gemini/id6477489729',
                'android_url' => 'https://play.google.com/store/apps/details?id=com.google.android.apps.bard',
                'windows_url' => null,
                'macos_url' => null,
                'web_url' => 'https://gemini.google.com',
                'region_note' => 'iOS 需境外 Apple ID 下载；Android 需 Google Play；桌面端用网页版；国内网络需加速',
                'scene_key' => 'ai.gemini', 'sort' => 30,
            ],
            [
                'slug' => 'grok', 'name' => 'Grok', 'company' => 'xAI',
                'tagline' => '实时资讯与幽默风格，深度搜索好用',
                'ios_url' => 'https://apps.apple.com/app/grok/id6670324846',
                'android_url' => 'https://play.google.com/store/apps/details?id=ai.x.grok',
                'windows_url' => null,
                'macos_url' => null,
                'web_url' => 'https://grok.com',
                'region_note' => 'iOS 需境外 Apple ID 下载；Android 需 Google Play；桌面端用网页版；国内网络需加速',
                'scene_key' => 'ai.general', 'sort' => 40,
            ],
            [
                'slug' => 'copilot', 'name' => 'Copilot', 'company' => 'Microsoft',
                'tagline' => '与 Office/Windows 打通，办公场景顺手',
                'ios_url' => 'https://apps.apple.com/app/microsoft-copilot/id541164041',
                'android_url' => 'https://play.google.com/store/apps/details?id=com.microsoft.copilot',
                'windows_url' => 'https://apps.microsoft.com/detail/9nht9rb2f4hd',
                'macos_url' => 'https://apps.apple.com/app/microsoft-copilot/id541164041',
                'web_url' => 'https://copilot.microsoft.com',
                'region_note' => 'iOS/macOS 需境外 Apple ID 下载；Android 需 Google Play；国内网络需加速',
                'scene_key' => 'ai.general', 'sort' => 50,
            ],
            [
                'slug' => 'perplexity', 'name' => 'Perplexity', 'company' => 'Perplexity AI',
                'tagline' => '带出处引用的 AI 搜索，查资料首选',
                'ios_url' => 'https://apps.apple.com/app/perplexity-ask-anything/id1668000334',
                'android_url' => 'https://play.google.com/store/apps/details?id=ai.perplexity.app.android',
                'windows_url' => 'https://www.perplexity.ai/download',
                'macos_url' => 'https://www.perplexity.ai/download',
                'web_url' => 'https://www.perplexity.ai',
                'region_note' => 'iOS 需境外 Apple ID 下载；Android 需 Google Play；国内网络需加速',
                'scene_key' => 'ai.general', 'sort' => 60,
            ],
            [
                'slug' => 'deepseek', 'name' => 'DeepSeek', 'company' => '深度求索',
                'tagline' => '国产推理强手，深度思考模式出名',
                'ios_url' => 'https://apps.apple.com/app/deepseek-ai-assistant/id6737597349',
                'android_url' => 'https://play.google.com/store/apps/details?id=com.deepseek.chat',
                'windows_url' => null,
                'macos_url' => null,
                'web_url' => 'https://chat.deepseek.com',
                'region_note' => '国内可直接下载使用；Android 也可从官网下载安装包；桌面端用网页版',
                'scene_key' => 'ai.general', 'sort' => 70,
            ],
            [
                'slug' => 'doubao', 'name' => '豆包', 'company' => '字节跳动',
                'tagline' => '中文日常助手，语音与图片玩法多',
                'ios_url' => 'https://apps.apple.com/cn/app/id6459478672',
                'android_url' => 'https://www.doubao.com/download',
                'windows_url' => 'https://www.doubao.com/download',
                'macos_url' => 'https://www.doubao.com/download',
                'web_url' => 'https://www.doubao.com/chat',
                'region_note' => '国内可直接下载使用',
                'scene_key' => 'ai.general', 'sort' => 80,
            ],
            [
                'slug' => 'kimi', 'name' => 'Kimi', 'company' => '月之暗面',
                'tagline' => '长文本阅读与文件解析见长',
                'ios_url' => 'https://apps.apple.com/cn/app/id6474233312',
                'android_url' => 'https://www.kimi.com/download',
                'windows_url' => 'https://www.kimi.com/download',
                'macos_url' => 'https://www.kimi.com/download',
                'web_url' => 'https://www.kimi.com',
                'region_note' => '国内可直接下载使用',
                'scene_key' => 'ai.general', 'sort' => 90,
            ],
        ];
    }

    public function run(): void
    {
        foreach (self::catalog() as $row) {
            AiAppRecommendation::updateOrCreate(
                ['slug' => $row['slug']],
                array_merge($row, ['enabled' => true])
            );
        }
    }
}
