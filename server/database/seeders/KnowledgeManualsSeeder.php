<?php

namespace Database\Seeders;

use App\Models\Knowledge;
use Illuminate\Database\Seeder;

/**
 * 三本使用手册（客户端 / 个人中心 / 管理后台）写入知识库 v2_knowledge。
 * 单一数据源：md 源文件在 server/docs/manuals/，本种子转 HTML 后
 * updateOrCreate 到知识库；个人中心「使用文档」与管理后台
 * 「系统管理 → 知识库管理」读同一张表，改一处两处同步。
 * 功能变更时先改 md 再重跑本种子：php artisan db:seed --class=KnowledgeManualsSeeder
 * 幂等：按 (language, category, title) 更新，重跑不重复。
 */
class KnowledgeManualsSeeder extends Seeder
{
    /** @var array<int, array{sort:int,title:string,file:string}> */
    public const MANUALS = [
        ['sort' => 11, 'title' => '客户端使用手册', 'file' => 'client-manual.md'],
        ['sort' => 12, 'title' => '个人中心使用手册', 'file' => 'personal-center-manual.md'],
        ['sort' => 13, 'title' => '管理后台使用手册', 'file' => 'admin-manual.md'],
    ];

    public function run(): void
    {
        $now = time();
        foreach (self::MANUALS as $manual) {
            $path = base_path('docs/manuals/' . $manual['file']);
            if (!is_file($path)) {
                $this->command?->warn("手册源文件缺失，跳过：{$path}");
                continue;
            }
            Knowledge::updateOrCreate(
                ['language' => 'zh-CN', 'category' => '使用文档', 'title' => $manual['title']],
                [
                    'body' => self::markdownToHtml((string) file_get_contents($path)),
                    'sort' => $manual['sort'],
                    'show' => true,
                    'created_at' => $now,
                    'updated_at' => $now,
                ]
            );
        }
    }

    /**
     * 手册专用极简 Markdown 转 HTML：标题、段落、无序/有序列表、
     * 引用、粗体、行内代码、链接。先转义再渲染，不执行源文件 HTML。
     */
    public static function markdownToHtml(string $markdown): string
    {
        $lines = preg_split('/\r\n|\r|\n/', $markdown) ?: [];
        $html = [];
        $listType = null;
        $closeList = function () use (&$html, &$listType) {
            if ($listType !== null) {
                $html[] = '</' . $listType . '>';
                $listType = null;
            }
        };
        foreach ($lines as $line) {
            $trim = trim($line);
            if ($trim === '') {
                $closeList();
                continue;
            }
            if (preg_match('/^(#{1,4})\s+(.+)$/', $trim, $m)) {
                $closeList();
                $level = min(4, strlen($m[1]) + 1); // 手册 H1 在知识库里降为 H2
                $html[] = "<h{$level}>" . self::inline($m[2]) . "</h{$level}>";
                continue;
            }
            if (preg_match('/^[-*]\s+(.+)$/', $trim, $m)) {
                if ($listType !== 'ul') {
                    $closeList();
                    $html[] = '<ul>';
                    $listType = 'ul';
                }
                $html[] = '<li>' . self::inline($m[1]) . '</li>';
                continue;
            }
            if (preg_match('/^\d+[.、]\s+(.+)$/', $trim, $m)) {
                if ($listType !== 'ol') {
                    $closeList();
                    $html[] = '<ol>';
                    $listType = 'ol';
                }
                $html[] = '<li>' . self::inline($m[1]) . '</li>';
                continue;
            }
            $closeList();
            if (str_starts_with($trim, '>')) {
                $html[] = '<blockquote>' . self::inline(trim(substr($trim, 1))) . '</blockquote>';
                continue;
            }
            $html[] = '<p>' . self::inline($trim) . '</p>';
        }
        $closeList();
        return implode("\n", $html);
    }

    private static function inline(string $text): string
    {
        $escaped = htmlspecialchars($text, ENT_QUOTES, 'UTF-8');
        $escaped = preg_replace('/`([^`]+)`/', '<code>$1</code>', $escaped) ?? $escaped;
        $escaped = preg_replace('/\*\*([^*]+)\*\*/', '<strong>$1</strong>', $escaped) ?? $escaped;
        $escaped = preg_replace(
            '/\[([^\]]+)\]\((https?:[^)\s]+)\)/',
            '<a href="$2" target="_blank" rel="noopener">$1</a>',
            $escaped
        ) ?? $escaped;
        return $escaped;
    }
}
