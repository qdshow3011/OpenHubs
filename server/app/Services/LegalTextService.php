<?php
namespace App\Services;

/**
 * 方案七第1/2/3项：协议文本框架（境外主体占位）。
 * 主体法定名称/地址/客服邮箱由 EntityService 注入；未就绪时只显示
 * BestHubs 品牌。繁体（香港用词）为主，简体可切换。适用法：香港法。
 */
class LegalTextService
{
    public static function document(string $doc, string $lang = 'zh-Hant'): ?array
    {
        $lang = $lang === 'zh-Hans' ? 'zh-Hans' : 'zh-Hant';
        $entity = EntityService::info();
        $name = $entity['display_name'];
        $support = $entity['support_email'] !== '' ? $entity['support_email'] : 'BestHubs';
        $docs = self::texts($name, $support);
        if (!isset($docs[$doc])) return null;
        return ['doc' => $doc, 'lang' => $lang, 'entity' => $entity,
            'title' => $docs[$doc][$lang]['title'], 'body' => $docs[$doc][$lang]['body']];
    }

    private static function texts(string $name, string $support): array
    {
        return [
            'terms' => [
                'zh-Hant' => ['title' => '服務條款', 'body' =>
                    "本條款由 {$name}（下稱「本公司」）與用戶訂立。BestHubs 提供 AI 應用加速軟件及模型試用服務，按量計費：VPN 流量每 GB 人民幣 0.35 元（約港幣 0.38 元，以後台匯率為準）乘節點倍率，AI Token 按量扣減賬戶餘額。增值以港幣或美元經境外支付通道結算，入賬折算人民幣餘額。用戶須自行確保使用方式符合所在地法律。本條款受香港法律管轄，爭議提交香港仲裁解決。客服：{$support}。"],
                'zh-Hans' => ['title' => '服务条款', 'body' =>
                    "本条款由 {$name}（下称「本公司」）与用户订立。BestHubs 提供 AI 应用加速软件及模型试用服务，按量计费：VPN 流量每 GB 人民币 0.35 元（约港币 0.38 元，以后台汇率为准）乘节点倍率，AI Token 按量扣减账户余额。充值以港币或美元经境外支付通道结算，入账折算人民币余额。用户须自行确保使用方式符合所在地法律。本条款受香港法律管辖，争议提交香港仲裁解决。客服：{$support}。"],
            ],
            'privacy' => [
                'zh-Hant' => ['title' => '私隱政策', 'body' =>
                    "{$name} 僅收集提供服務所需的最少資料：賬戶電郵、賬單與用量統計。伺服器與數據存放於境外；連接流量只作用量統計，不記錄內容日誌。我們不出售個人資料。查詢或刪除資料請聯絡：{$support}。"],
                'zh-Hans' => ['title' => '隐私政策', 'body' =>
                    "{$name} 仅收集提供服务所需的最少资料：账户邮箱、账单与用量统计。服务器与数据存放于境外；连接流量只作用量统计，不记录内容日志。我们不出售个人资料。查询或删除资料请联络：{$support}。"],
            ],
            'refund' => [
                'zh-Hant' => ['title' => '退款政策', 'body' =>
                    "未使用餘額可申請退款至原支付方式，通道手續費不退；已消耗的流量與 Token 費用不退。拒付（chargeback）將凍結賬戶待核實。申請：{$support}，請附訂單編號。"],
                'zh-Hans' => ['title' => '退款政策', 'body' =>
                    "未使用余额可申请退款至原支付方式，通道手续费不退；已消耗的流量与 Token 费用不退。拒付（chargeback）将冻结账户待核实。申请：{$support}，请附订单编号。"],
            ],
        ];
    }
}
