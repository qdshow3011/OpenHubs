<?php
namespace App\Services\Ai;

use App\Models\AiAppUsageStat;
use App\Models\AiInternalApp;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * 方案12第3项：应用使用次数按账号统计。
 * 计数口径：进入具体应用并完成一次有效操作计1；同一次进入（session_id）
 * 连续多次操作只计1；仅打开未操作不调用本服务即不计数。
 * 未登录本机计数登录后经 merge 合并到账号。排序：次数多者前，
 * 同次数最近使用前，均未用/同时间按上线时间从新到旧。
 */
class AiAppUsageService
{
    public function ready(): bool
    {
        try { return Schema::hasTable('v2_ai_app_usage_stat'); } catch (\Throwable) { return false; }
    }

    /** @return array<string,array{use_count:int,last_used_at:?string}> key=>stat */
    public function statsFor(?int $userId): array
    {
        if (!$userId || !$this->ready()) return [];
        return AiAppUsageStat::where('user_id', $userId)->get()
            ->mapWithKeys(fn ($s) => [$s->app_key => [
                'use_count' => (int) $s->use_count,
                'last_used_at' => $s->last_used_at?->toIso8601String(),
            ]])->all();
    }

    /** 全用户总次数（后台运营参考，不影响个人排序） */
    public function totals(): array
    {
        if (!$this->ready()) return [];
        return AiAppUsageStat::selectRaw('app_key, SUM(use_count) as total, COUNT(DISTINCT user_id) as users')
            ->groupBy('app_key')->get()
            ->mapWithKeys(fn ($r) => [$r->app_key => ['total_use_count'=>(int)$r->total,'user_count'=>(int)$r->users]])->all();
    }

    /**
     * 记录一次有效使用。$sessionId 为同一次进入的标识（客户端进入应用时生成），
     * 同 session 重复上报不重复计数。返回 [counted, use_count, last_used_at]。
     */
    public function record(int $userId, string $appKey, ?string $sessionId = null): array
    {
        if (!$this->ready()) return ['counted'=>false,'use_count'=>0,'last_used_at'=>null];
        return DB::transaction(function () use ($userId, $appKey, $sessionId) {
            $counted = true;
            if ($sessionId !== null && trim($sessionId) !== '' && Schema::hasTable('v2_ai_app_usage_event')) {
                $exists = DB::table('v2_ai_app_usage_event')
                    ->where('user_id',$userId)->where('app_key',$appKey)
                    ->where('session_id', mb_substr(trim($sessionId),0,128))->exists();
                if ($exists) $counted = false;
                else DB::table('v2_ai_app_usage_event')->insert([
                    'user_id'=>$userId,'app_key'=>$appKey,
                    'session_id'=>mb_substr(trim($sessionId),0,128),
                    'created_at'=>date('Y-m-d H:i:s'),'updated_at'=>date('Y-m-d H:i:s'),
                ]);
            }
            $stat = AiAppUsageStat::where('user_id',$userId)->where('app_key',$appKey)->lockForUpdate()->first();
            if (!$stat) {
                $stat = AiAppUsageStat::create(['user_id'=>$userId,'app_key'=>$appKey,'use_count'=>0]);
            }
            if ($counted) {
                $stat->use_count = (int)$stat->use_count + 1;
                $stat->last_used_at = now();
                $stat->save();
            }
            return ['counted'=>$counted,'use_count'=>(int)$stat->use_count,
                'last_used_at'=>$stat->last_used_at?->toIso8601String()];
        });
    }

    /** 未登录本机计数合并：items=[{key,count,last_used_at}]，次数累加、最近时间取较新 */
    public function merge(int $userId, array $items): array
    {
        $out = [];
        if (!$this->ready()) return $out;
        foreach ($items as $item) {
            if (!is_array($item)) continue;
            $key = (string)($item['key'] ?? $item['app_key'] ?? '');
            $count = max(0, min(100000, (int)($item['count'] ?? $item['use_count'] ?? 0)));
            if ($key === 'search' || $count === 0 || AiInternalApp::findByKey($key) === null) continue;
            $last = null;
            if (!empty($item['last_used_at'])) {
                try { $last = \Carbon\Carbon::parse($item['last_used_at']); } catch (\Throwable) {}
            }
            DB::transaction(function () use ($userId,$key,$count,$last,&$out) {
                $stat = AiAppUsageStat::where('user_id',$userId)->where('app_key',$key)->lockForUpdate()->first()
                    ?: AiAppUsageStat::create(['user_id'=>$userId,'app_key'=>$key,'use_count'=>0]);
                $stat->use_count = (int)$stat->use_count + $count;
                if ($last && (!$stat->last_used_at || $last->gt($stat->last_used_at))) $stat->last_used_at = $last;
                if (!$stat->last_used_at) $stat->last_used_at = now();
                $stat->save();
                $out[$key] = ['use_count'=>(int)$stat->use_count,'last_used_at'=>$stat->last_used_at?->toIso8601String()];
            });
        }
        return $out;
    }

    /**
     * 方案12排序：已用组在前（次数降序→最近使用降序→上线新到旧），
     * 未用组在后（上线新到旧）。$stats 为 statsFor 结果。
     * @param AiInternalApp[] $apps @return AiInternalApp[]
     */
    public static function sortApps(array $apps, array $stats): array
    {
        usort($apps, function (AiInternalApp $a, AiInternalApp $b) use ($stats) {
            $ca = (int)($stats[$a->key]['use_count'] ?? 0);
            $cb = (int)($stats[$b->key]['use_count'] ?? 0);
            if (($ca > 0) !== ($cb > 0)) return $ca > 0 ? -1 : 1;
            if ($ca !== $cb) return $cb <=> $ca;
            $la = $stats[$a->key]['last_used_at'] ?? null;
            $lb = $stats[$b->key]['last_used_at'] ?? null;
            if ($la !== $lb) {
                if ($la === null) return 1;
                if ($lb === null) return -1;
                return strcmp((string)$lb, (string)$la);
            }
            $ta = $a->launched_at ? strtotime((string)$a->launched_at) : 0;
            $tb = $b->launched_at ? strtotime((string)$b->launched_at) : 0;
            if ($ta !== $tb) return $tb <=> $ta;
            return (int)($a->recommend_sort ?? 0) <=> (int)($b->recommend_sort ?? 0);
        });
        return $apps;
    }
}
