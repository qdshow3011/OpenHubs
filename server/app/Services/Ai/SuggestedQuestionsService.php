<?php

namespace App\Services\Ai;

use Carbon\Carbon;

/**
 * 方案五第14项：AI应用新建会话「为你推荐」问题。
 *
 * 问题池优先取后台配置 config('ai.suggested_questions')
 * （admin_setting 键 ai_suggested_questions，AI系统配置保存接口可改，
 * 元素为字符串或 {text, category}），未配置时用内置轮换池。
 * 内置池含时事占位（{date} 替换为当天日期），不写死具体新闻，
 * 避免过期或虚构。每次按 seed 轮换取约 4 条，seed 不同批次不同；
 * 客户端每次新建会话传随机 seed 即可不重复同一批。
 */
class SuggestedQuestionsService
{
    public const DEFAULT_COUNT = 4;
    public const MAX_COUNT = 8;

    /** 内置轮换池：常用提问 + 时事占位（{date} 当天替换） */
    private const BUILTIN_POOL = [
        ['text' => '今天（{date}）有哪些值得关注的时事热点？帮我梳理要点', 'category' => '时事'],
        ['text' => '用三句话总结今天（{date}）的科技新闻', 'category' => '时事'],
        ['text' => '帮我写一封简洁得体的商务邮件', 'category' => '写作'],
        ['text' => '把这段话改得更口语、更自然', 'category' => '写作'],
        ['text' => '解释一下什么是通货膨胀，用生活中的例子', 'category' => '解释'],
        ['text' => '用通俗的话讲讲人工智能大模型是怎么工作的', 'category' => '解释'],
        ['text' => '帮我制定一个一周健身计划，适合新手', 'category' => '生活'],
        ['text' => '冰箱里只有鸡蛋、番茄和面条，能做什么菜？', 'category' => '生活'],
        ['text' => '帮我规划一次三天的旅行行程', 'category' => '生活'],
        ['text' => '这段代码有什么问题？帮我优化一下', 'category' => '编程'],
        ['text' => '用 Python 写一个批量重命名文件的脚本', 'category' => '编程'],
        ['text' => '帮我把这段中文翻译成地道的英文', 'category' => '翻译'],
        ['text' => '分析一下这个行业的市场前景和风险', 'category' => '分析'],
        ['text' => '帮我列一个做决策时要考虑的清单', 'category' => '分析'],
        ['text' => '推荐三本值得读的书，并说明理由', 'category' => '阅读'],
        ['text' => '教我一个快速记住英语单词的方法', 'category' => '学习'],
    ];

    /**
     * @return array{questions: list<array{text: string, category: string}>, source: string, generated_at: string}
     */
    public function pick(?int $seed = null, int $count = self::DEFAULT_COUNT, ?Carbon $now = null): array
    {
        $now ??= Carbon::now();
        $count = max(1, min(self::MAX_COUNT, $count));
        [$pool, $source] = $this->pool();
        $pool = array_map(fn (array $item) => [
            'text' => str_replace('{date}', $now->format('Y年n月j日'), $item['text']),
            'category' => $item['category'],
        ], $pool);

        // 按 seed 确定性洗牌：同 seed 同批次，不同 seed 轮换到不同组合
        $seed ??= (int) $now->format('Ymd');
        $indexed = [];
        foreach ($pool as $i => $item) {
            $indexed[] = ['rank' => crc32($seed . ':' . $i . ':' . $item['text']), 'item' => $item];
        }
        usort($indexed, fn ($a, $b) => $a['rank'] <=> $b['rank']);
        $questions = array_map(fn ($row) => $row['item'], array_slice($indexed, 0, min($count, count($indexed))));

        return [
            'questions' => array_values($questions),
            'source' => $source,
            'generated_at' => $now->toIso8601String(),
        ];
    }

    /** @return array{0: list<array{text: string, category: string}>, 1: string} */
    private function pool(): array
    {
        $configured = config('ai.suggested_questions');
        if (is_string($configured)) {
            $configured = json_decode($configured, true);
        }
        if (is_array($configured)) {
            $pool = [];
            foreach ($configured as $item) {
                if (is_string($item) && trim($item) !== '') {
                    $pool[] = ['text' => trim($item), 'category' => '推荐'];
                } elseif (is_array($item) && !empty($item['text']) && is_string($item['text'])) {
                    $pool[] = [
                        'text' => trim($item['text']),
                        'category' => is_string($item['category'] ?? null) && $item['category'] !== ''
                            ? $item['category'] : '推荐',
                    ];
                }
            }
            if ($pool !== []) {
                return [$pool, 'admin'];
            }
        }
        return [self::BUILTIN_POOL, 'builtin'];
    }
}
