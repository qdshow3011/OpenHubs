<?php

namespace App\Services\Billing;

use App\Models\Notice;
use App\Models\NoticeRead;
use Illuminate\Support\Facades\Schema;

/**
 * 公告栏（方案第 5/7 节）：自动公告与管理员手动公告分开标记（kind），
 * 同一天同类自动公告合并为一条逐项列明，不刷屏；未读红点按用户记。
 */
class NoticeService
{
    /** 新模型入围公告（当日合并）$models: list of array{name,provider,group,rank,index,tagline,prompt_cny,completion_cny,model_id,reentered} */
    public static function publishNewModels(array $models): ?Notice
    {
        if ($models === []) {
            return null;
        }
        $lines = [];
        foreach ($models as $m) {
            $group = ($m['group'] ?? '') === 'open' ? '开源精选' : '闭源精选';
            $re = !empty($m['reentered']) ? '（重新入围）' : '';
            $lines[] = sprintf(
                '• %s（%s，%s第 %d 名，智能指数 %s）%s：%s 输入 ¥%s / 输出 ¥%s（每百万 token）',
                $m['name'], $m['provider'], $group, (int) $m['rank'],
                $m['index'] ?? '-', $re, $m['tagline'] ?? '',
                $m['prompt_cny'] ?? '-', $m['completion_cny'] ?? '-'
            );
        }
        return self::mergeDaily('model_new', '新模型入围精选榜单，欢迎试用',
            "以下模型新入围 BestHubs 精选榜单，可在「AI应用-模型试用」中直接试用：\n" . implode("\n", $lines),
            ['models' => $models]);
    }

    /** 调价公告（当日合并）$changes: list of array{param,old,new} */
    public static function publishPriceChange(array $changes): ?Notice
    {
        if ($changes === []) {
            return null;
        }
        $lines = [];
        foreach ($changes as $c) {
            $label = PricingService::PARAMS[$c['param']][1] ?? $c['param'];
            $unit = PricingService::PARAMS[$c['param']][2] ?? '';
            $fmt = fn ($v) => is_array($v) ? implode('/', $v) : (string) $v;
            $lines[] = sprintf('• %s：%s → %s%s', $label, $fmt($c['old']), $fmt($c['new']), $unit ? "（{$unit}）" : '');
        }
        return self::mergeDaily('price_change', '价格参数调整公告',
            "以下价格参数已调整，即时生效，已发生消费不回溯：\n" . implode("\n", $lines),
            ['changes' => $changes]);
    }

    /**
     * 当日同类自动公告合并：已有当日同 kind 公告则追加内容行并合并 payload，
     * 否则新建。合并后重新置为未读（删已读记录），保证红点提醒。
     */
    private static function mergeDaily(string $kind, string $title, string $content, array $payload): Notice
    {
        $dayStart = strtotime(date('Y-m-d'));
        $existing = Notice::where('kind', $kind)->where('created_at', '>=', $dayStart)
            ->orderByDesc('id')->first();
        if ($existing) {
            $existing->content = rtrim((string) $existing->content) . "\n" . self::stripHeader($content);
            $oldPayload = is_array($existing->payload) ? $existing->payload : (json_decode((string) $existing->payload, true) ?: []);
            foreach ($payload as $k => $v) {
                $oldPayload[$k] = array_merge($oldPayload[$k] ?? [], is_array($v) ? $v : [$v]);
            }
            $existing->payload = $oldPayload;
            $existing->show = true;
            $existing->updated_at = time();
            $existing->save();
            if (Schema::hasTable('v2_notice_read')) {
                NoticeRead::where('notice_id', $existing->id)->delete();
            }
            return $existing;
        }
        return Notice::create([
            'title' => $title,
            'content' => $content,
            'show' => true,
            'kind' => $kind,
            'payload' => $payload,
            'sort' => 0,
        ]);
    }

    private static function stripHeader(string $content): string
    {
        $pos = strpos($content, "\n");
        return $pos === false ? $content : substr($content, $pos + 1);
    }

    public static function unreadCount(int $userId): int
    {
        if (!Schema::hasTable('v2_notice_read')) {
            return 0;
        }
        return Notice::where('show', true)
            ->whereNotIn('id', NoticeRead::where('user_id', $userId)->select('notice_id'))
            ->count();
    }

    public static function markRead(int $userId, array $noticeIds): void
    {
        if (!Schema::hasTable('v2_notice_read')) {
            return;
        }
        foreach ($noticeIds as $id) {
            NoticeRead::firstOrCreate(
                ['user_id' => $userId, 'notice_id' => (int) $id],
                ['read_at' => time()]
            );
        }
    }

    public static function readIds(int $userId): array
    {
        if (!Schema::hasTable('v2_notice_read')) {
            return [];
        }
        return NoticeRead::where('user_id', $userId)->pluck('notice_id')->map(fn ($v) => (int) $v)->all();
    }
}
