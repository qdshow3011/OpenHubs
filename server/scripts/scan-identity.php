<?php
/**
 * 方案七第2项验收：用户可见面个人/国内标识关键词扫描（零命中）。
 * 范围：落地页/协议/个人中心/知识库种子/公告与协议文案/邮件发件人配置。
 * 内部代码标识（通道 code、类名、历史迁移）不在用户可见面，不计。
 */
$root = dirname(__DIR__);
$surfaces = [
    'resources/views/landing.blade.php', 'resources/views/legal.blade.php',
    'resources/views/personal-center.blade.php', 'public/assets/personal-center.js',
    'database/seeders/KnowledgeDocsSeeder.php', 'database/seeders/KnowledgeManualsSeeder.php',
    'app/Services/LegalTextService.php', 'app/Services/Billing/NoticeService.php',
    'config/besthubs.php', 'config/mail.php',
];
$keywords = ['陈祖开', '祖开', 'qdshow', 'czk@', '163.com', '青岛', '华城', '盛城', '瑞信',
    '开算', '慧地', 'ICP', '备案号', '支付宝', '微信支付', 'KEpay', '软件年费', '599'];
$hits = 0;
foreach ($surfaces as $rel) {
    $path = $root . '/' . $rel;
    if (!is_file($path)) { echo "MISSING $rel\n"; $hits++; continue; }
    $lines = file($path);
    foreach ($lines as $i => $line) {
        foreach ($keywords as $kw) {
            if (str_contains($line, $kw)) {
                echo "HIT $rel:" . ($i + 1) . " [$kw] " . trim($line) . "\n";
                $hits++;
            }
        }
    }
}
echo $hits === 0 ? "SCAN CLEAN: 用户可见面关键词零命中（" . count($surfaces) . " 个文件）\n" : "SCAN HITS: $hits\n";
exit($hits === 0 ? 0 : 1);
