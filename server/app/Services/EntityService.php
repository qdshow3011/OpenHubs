<?php
namespace App\Services;

/** 境外主体信息（方案七第1/2项）：后台填入优先，未填只露品牌名。 */
class EntityService
{
    public static function info(): array
    {
        $cfg = function_exists('config') ? (array) config('besthubs.entity', []) : [];
        $get = function (string $key) use ($cfg) {
            try { $v = function_exists('admin_setting') ? admin_setting('entity_' . $key, null) : null; } catch (\Throwable) { $v = null; }
            $v = is_string($v) ? trim($v) : '';
            return $v !== '' ? $v : trim((string) ($cfg[$key] ?? ''));
        };
        $legal = $get('legal_name');
        return [
            'brand' => 'BestHubs',
            'legal_name' => $legal,
            // 收据/协议抬头：主体未就绪时为品牌名，就绪后为法定名称
            'display_name' => $legal !== '' ? $legal : 'BestHubs',
            'entity_ready' => $legal !== '',
            'registration_no' => $get('registration_no'),
            'address' => $get('address'),
            'jurisdiction' => $get('jurisdiction') ?: 'Hong Kong',
            'support_email' => $get('support_email'),
            'governing_law' => 'Hong Kong',
        ];
    }
}
