<?php

namespace App\Services\Ai;

use App\Models\AiPersonaPack;
use App\Models\AiUserPersona;
use App\Models\User;
use App\Services\Billing\WalletService;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * 角色形象包服务（AI应用商店第一批）：
 * - 列表/购买/启用；购买走 WalletService 统一余额账本（type=persona_pack，
 *   已加入 SPEND_TYPES，赠送余额可抵），余额不足人话拒绝且不扣费，
 *   已拥有不重复扣费（user+pack 唯一键兜底并发）。
 * - 默认包免费、人人拥有；未启用任何形象时 active=default。
 * - active 形象的 tone_prompt 由 activeSystemPrompt() 注入 AI 对话
 *   （主对话 AiController::chat 与通用对话应用 runGenericChat）。
 */
class AiPersonaService
{
    public function tablesReady(): bool
    {
        try {
            return Schema::hasTable('v2_ai_persona_pack')
                && Schema::hasTable('v2_ai_user_persona');
        } catch (\Throwable) {
            return false;
        }
    }

    /** 种子出厂形象包（幂等，只建不存在的，不覆盖后台已改价格/上下架/语气） */
    public function seedDefaults(): void
    {
        if (!$this->tablesReady()) {
            return;
        }
        foreach (AiPersonaPack::DEFINITIONS as $key => $def) {
            AiPersonaPack::firstOrCreate(['key' => $key], $def + ['enabled' => true]);
        }
    }

    /** 已上架形象包（按 sort）；表未建时回退到出厂定义（未持久化实例） */
    public function packs(): array
    {
        if ($this->tablesReady()) {
            $this->seedDefaults();
            return AiPersonaPack::where('enabled', true)
                ->orderBy('sort')->orderBy('id')->get()->all();
        }
        $packs = [];
        foreach (AiPersonaPack::DEFINITIONS as $key => $def) {
            $packs[] = new AiPersonaPack($def + ['key' => $key, 'enabled' => true]);
        }
        return $packs;
    }

    /** 用户拥有的 pack_key 集合（默认包恒拥有） */
    public function ownedKeys(int $userId): array
    {
        $owned = [AiPersonaPack::DEFAULT_KEY => true];
        if ($this->tablesReady()) {
            foreach (AiUserPersona::where('user_id', $userId)->pluck('pack_key') as $key) {
                $owned[(string) $key] = true;
            }
        }
        return $owned;
    }

    /** 当前启用形象 key（无记录时为默认包） */
    public function activeKey(int $userId): string
    {
        if ($this->tablesReady()) {
            $key = AiUserPersona::where('user_id', $userId)
                ->where('active', true)->value('pack_key');
            if (is_string($key) && $key !== '') {
                return $key;
            }
        }
        return AiPersonaPack::DEFAULT_KEY;
    }

    /** GET /ai/persona-packs 下发 */
    public function listForUser(User $user): array
    {
        $owned = $this->ownedKeys((int) $user->id);
        $active = $this->activeKey((int) $user->id);
        return [
            'packs' => array_map(
                fn (AiPersonaPack $pack) => $pack->toPublicArray(
                    isset($owned[(string) $pack->key]),
                    (string) $pack->key === $active
                ),
                $this->packs()
            ),
            'active_key' => $active,
            'balance_cents' => (int) $user->balance,
        ];
    }

    /**
     * 购买形象包。已拥有（含默认包）直接成功不扣费；
     * 余额不足抛 AiQuotaException（402，人话）且不扣费、不落拥有记录。
     *
     * @return array{pack:array,balance_cents:int,already_owned:bool,charged_cents:int}
     */
    public function buy(User $user, string $key): array
    {
        $pack = $this->findEnabledPack($key);
        if (!$pack) {
            throw new AiQuotaException('形象包不存在或已下架', 404, 'persona_pack_not_found');
        }
        if (!$this->tablesReady()) {
            throw new AiQuotaException('形象包暂未开放，请稍后再试', 503, 'persona_pack_unavailable');
        }
        $owned = $this->ownedKeys((int) $user->id);
        if (isset($owned[$key])) {
            return $this->buyResult($user, $pack, true, 0);
        }
        $price = (int) $pack->price_cents;
        $charged = 0;
        try {
        DB::transaction(function () use ($user, $pack, $key, $price, &$charged) {
            // 先落拥有记录（唯一键防并发重复购买），再扣费；扣费失败整体回滚
            AiUserPersona::create([
                'user_id' => (int) $user->id,
                'pack_key' => $key,
                'active' => false,
            ]);
            if ($price > 0) {
                $locked = User::lockForUpdate()->findOrFail($user->id);
                if ((int) $locked->balance < $price) {
                    throw new AiQuotaException(
                        '余额不足，购买「' . $pack->name . '」需要 ¥'
                        . number_format($price / 100, 2) . '，当前余额 ¥'
                        . number_format(((int) $locked->balance) / 100, 2) . '，请充值后再试',
                        402,
                        'insufficient_balance'
                    );
                }
                WalletService::apply(
                    (int) $user->id,
                    -$price,
                    WalletService::TYPE_PERSONA_PACK,
                    'persona_pack:' . $key . ':' . $user->id,
                    '购买形象包「' . $pack->name . '」',
                    ['pack_key' => $key]
                );
                $charged = $price;
            }
        });
        } catch (\Illuminate\Database\QueryException $e) {
            // 并发重复购买撞唯一键：事务已回滚未扣费，按已拥有返回
            if (isset($this->ownedKeys((int) $user->id)[$key])) {
                $user->refresh();
                return $this->buyResult($user, $pack, true, 0);
            }
            throw $e;
        }
        $user->refresh();
        return $this->buyResult($user, $pack, false, $charged);
    }

    /**
     * 启用形象包（切换 active 唯一）。未拥有拒绝（403，人话）；
     * 默认包人人可启用（回到默认形象）。
     *
     * @return array{active_key:string,pack:array,balance_cents:int}
     */
    public function activate(User $user, string $key): array
    {
        $pack = $this->findEnabledPack($key);
        if (!$pack) {
            throw new AiQuotaException('形象包不存在或已下架', 404, 'persona_pack_not_found');
        }
        if (!$this->tablesReady()) {
            throw new AiQuotaException('形象包暂未开放，请稍后再试', 503, 'persona_pack_unavailable');
        }
        $owned = $this->ownedKeys((int) $user->id);
        if (!isset($owned[$key])) {
            throw new AiQuotaException('尚未拥有「' . $pack->name . '」，请先购买后再启用', 403, 'persona_pack_not_owned');
        }
        DB::transaction(function () use ($user, $key) {
            AiUserPersona::where('user_id', $user->id)->update(['active' => false]);
            AiUserPersona::updateOrCreate(
                ['user_id' => (int) $user->id, 'pack_key' => $key],
                ['active' => true]
            );
        });
        return [
            'active_key' => $key,
            'pack' => $pack->toPublicArray(true, true),
            'balance_cents' => (int) $user->balance,
        ];
    }

    /**
     * 当前启用形象的 system prompt 片段（注入 AI 对话）；
     * 默认形象/未购买/表未建时返回 null，不影响原对话。永不抛错。
     */
    public function activeSystemPrompt(int $userId): ?string
    {
        try {
            if (!$this->tablesReady()) {
                return null;
            }
            $key = $this->activeKey($userId);
            if ($key === AiPersonaPack::DEFAULT_KEY) {
                return null;
            }
            $pack = AiPersonaPack::where('key', $key)->where('enabled', true)->first();
            if (!$pack) {
                return null;
            }
            $parts = [];
            $name = trim((string) ($pack->assistant_name ?? ''));
            if ($name !== '') {
                $parts[] = '你现在的形象名字是「' . $name . '」，用户问起时以此自称。';
            }
            $tone = trim((string) ($pack->tone_prompt ?? ''));
            if ($tone !== '') {
                $parts[] = $tone;
            }
            return $parts === [] ? null : implode("\n", $parts);
        } catch (\Throwable) {
            return null;
        }
    }

    private function findEnabledPack(string $key): ?AiPersonaPack
    {
        foreach ($this->packs() as $pack) {
            if ((string) $pack->key === $key) {
                return $pack;
            }
        }
        return null;
    }

    private function buyResult(User $user, AiPersonaPack $pack, bool $alreadyOwned, int $charged): array
    {
        return [
            'pack' => $pack->toPublicArray(true, (string) $pack->key === $this->activeKey((int) $user->id)),
            'balance_cents' => (int) $user->balance,
            'already_owned' => $alreadyOwned,
            'charged_cents' => $charged,
        ];
    }
}
