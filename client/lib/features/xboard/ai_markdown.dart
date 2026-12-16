import 'package:shtong/widgets/widgets.dart';

import 'ai_internal_apps.dart';
import 'package:flutter/widgets.dart';

/// AI reply text (方案七第12项): 16.5pt on a 23.5pt line, one
/// point below the 方案六 17.5/24.9 with the leading tightened in
/// proportion. User bubbles keep their own 17/24.
TextStyle aiChatTextStyle(BuildContext context) =>
    AppTextStyle.custom(context, size: 16.5, leading: 23.5).copyWith(
      color: context.colorScheme.brightness == Brightness.dark
          ? null
          : AiBubbleColors.replyText,
    );

/// Minimal Markdown for chat replies: headings, lists, tables, fenced
/// code, quotes and inline bold/italic/code/links. Deliberately a subset
/// renderer (no HTML, no images) so model output can never inject layout
/// beyond text.
class AiMarkdown extends StatelessWidget {
  const AiMarkdown({super.key, required this.text, this.codeTheme = 'auto'});

  final String text;

  /// auto 跟随主题 / dark 深色代码块 / light 浅色代码块（外观设置）。
  final String codeTheme;

  @override
  Widget build(BuildContext context) {
    final blocks = _parseBlocks(text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, block) in blocks.indexed) ...[
          if (index > 0) const SizedBox(height: 15),
          _blockWidget(context, block),
        ],
      ],
    );
  }

  Widget _blockWidget(BuildContext context, _Block block) {
    final body = aiChatTextStyle(context);
    return switch (block.kind) {
      _BlockKind.heading => Text.rich(
        TextSpan(children: _inline(context, block.text)),
        style: AppTextStyle.custom(
          context,
          size: block.level <= 1
              ? 19.5
              : block.level == 2
              ? 17.5
              : 16.5,
          leading: block.level <= 1
              ? 24.5
              : block.level == 2
              ? 22.5
              : 23.5,
          weight: FontWeight.w600,
        ),
      ),
      _BlockKind.code => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: ShapeDecoration(
          color: switch (codeTheme) {
            'dark' => const Color(0xFF1E1E1E),
            'light' => const Color(0xFFF2F2F2),
            _ => AiBubbleColors.codeBackground,
          },
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Text(
            block.text,
            style: AppTextStyle.custom(context, size: 14, leading: 20).copyWith(
              fontFamily: 'JetBrainsMono',
              color: switch (codeTheme) {
                'dark' => const Color(0xFFE8E8E8),
                'light' => const Color(0xFF1A1A1A),
                _ => AiBubbleColors.codeText,
              },
            ),
          ),
        ),
      ),
      _BlockKind.list => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final item in block.items)
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.marker, style: body),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text.rich(
                      TextSpan(children: _inline(context, item.text)),
                      style: body,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      _BlockKind.table => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Table(
          defaultColumnWidth: const IntrinsicColumnWidth(),
          border: TableBorder.all(
            color: context.colorScheme.onSurfaceVariant.withValues(alpha: 0.35),
          ),
          children: [
            for (final (rowIndex, row) in block.rows.indexed)
              TableRow(
                children: [
                  for (final cell in row)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Text.rich(
                        TextSpan(children: _inline(context, cell)),
                        style: AppTextStyle.subheadline.of(
                          context,
                          emphasized: rowIndex == 0,
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
      _BlockKind.quote => Container(
        padding: const EdgeInsets.only(left: 10),
        decoration: ShapeDecoration(
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(2),
            side: const BorderSide(color: AiBubbleColors.quote, width: 3),
          ),
        ),
        child: Text.rich(
          TextSpan(children: _inline(context, block.text)),
          style: body.copyWith(color: AiBubbleColors.quote),
        ),
      ),
      _BlockKind.paragraph => Text.rich(
        TextSpan(children: _inline(context, block.text)),
        style: body,
      ),
    };
  }

  List<InlineSpan> _inline(BuildContext context, String text) {
    final spans = <InlineSpan>[];
    final pattern = RegExp(
      r'(\*\*[^*]+\*\*|__[^_]+__|`[^`]+`|\*[^*\n]+\*|_[^_\n]+_|\[[^\]]+\]\([^)]+\))',
    );
    var rest = text;
    while (rest.isNotEmpty) {
      final match = pattern.firstMatch(rest);
      if (match == null) {
        spans.add(TextSpan(text: rest));
        break;
      }
      if (match.start > 0) {
        spans.add(TextSpan(text: rest.substring(0, match.start)));
      }
      final token = match.group(0)!;
      if (token.startsWith('**') || token.startsWith('__')) {
        spans.add(
          TextSpan(
            text: token.substring(2, token.length - 2),
            style: AppTextStyle.emphasis,
          ),
        );
      } else if (token.startsWith('`')) {
        spans.add(
          TextSpan(
            text: token.substring(1, token.length - 1),
            style: const TextStyle(
              fontFamily: 'JetBrainsMono',
              color: AiBubbleColors.codeText,
              backgroundColor: AiBubbleColors.codeBackground,
            ),
          ),
        );
      } else if (token.startsWith('[')) {
        final label = token.substring(1, token.indexOf(']'));
        spans.add(
          TextSpan(
            text: label,
            style: const TextStyle(
              color: AiBubbleColors.link,
              decoration: TextDecoration.underline,
            ),
          ),
        );
      } else {
        spans.add(
          TextSpan(
            text: token.substring(1, token.length - 1),
            style: const TextStyle(fontStyle: FontStyle.italic),
          ),
        );
      }
      rest = rest.substring(match.end);
    }
    return spans;
  }
}

enum _BlockKind { heading, code, list, table, quote, paragraph }

class _ListItem {
  const _ListItem(this.marker, this.text);

  final String marker;
  final String text;
}

class _Block {
  const _Block(
    this.kind, {
    this.text = '',
    this.level = 0,
    this.items = const [],
    this.rows = const [],
  });

  final _BlockKind kind;
  final String text;
  final int level;
  final List<_ListItem> items;
  final List<List<String>> rows;
}

List<_Block> _parseBlocks(String source) {
  final lines = source.replaceAll('\r\n', '\n').split('\n');
  final blocks = <_Block>[];
  var i = 0;
  bool isTableRow(String line) =>
      line.trim().startsWith('|') && line.trim().endsWith('|');
  bool isTableDivider(String line) =>
      isTableRow(line) && RegExp(r'^[\s|:\-]+$').hasMatch(line.trim());
  List<String> cellsOf(String line) => [
    for (final cell
        in line.trim().substring(1, line.trim().length - 1).split('|'))
      cell.trim(),
  ];

  while (i < lines.length) {
    final line = lines[i];
    final trimmed = line.trim();
    if (trimmed.isEmpty) {
      i++;
      continue;
    }
    if (trimmed.startsWith('```')) {
      final buffer = <String>[];
      i++;
      while (i < lines.length && !lines[i].trim().startsWith('```')) {
        buffer.add(lines[i]);
        i++;
      }
      i++;
      blocks.add(_Block(_BlockKind.code, text: buffer.join('\n')));
      continue;
    }
    final heading = RegExp(r'^(#{1,6})\s+(.*)$').firstMatch(trimmed);
    if (heading != null) {
      blocks.add(
        _Block(
          _BlockKind.heading,
          text: heading.group(2)!,
          level: heading.group(1)!.length,
        ),
      );
      i++;
      continue;
    }
    if (isTableRow(line) &&
        i + 1 < lines.length &&
        isTableDivider(lines[i + 1])) {
      final rows = <List<String>>[cellsOf(line)];
      i += 2;
      while (i < lines.length && isTableRow(lines[i])) {
        rows.add(cellsOf(lines[i]));
        i++;
      }
      blocks.add(_Block(_BlockKind.table, rows: rows));
      continue;
    }
    final listMatch = RegExp(r'^\s*(?:[-*+]|(\d+)[.)])\s+(.*)$');
    if (listMatch.hasMatch(line)) {
      final items = <_ListItem>[];
      while (i < lines.length) {
        final match = listMatch.firstMatch(lines[i]);
        if (match == null) break;
        final number = match.group(1);
        items.add(
          _ListItem(number == null ? '•' : '$number.', match.group(2)!),
        );
        i++;
      }
      blocks.add(_Block(_BlockKind.list, items: items));
      continue;
    }
    if (trimmed.startsWith('>')) {
      final buffer = <String>[];
      while (i < lines.length && lines[i].trim().startsWith('>')) {
        buffer.add(lines[i].trim().replaceFirst(RegExp(r'^>\s?'), ''));
        i++;
      }
      blocks.add(_Block(_BlockKind.quote, text: buffer.join('\n')));
      continue;
    }
    final buffer = <String>[trimmed];
    i++;
    while (i < lines.length &&
        lines[i].trim().isNotEmpty &&
        !lines[i].trim().startsWith('```') &&
        !RegExp(r'^#{1,6}\s').hasMatch(lines[i].trim()) &&
        !listMatch.hasMatch(lines[i]) &&
        !lines[i].trim().startsWith('>')) {
      buffer.add(lines[i].trim());
      i++;
    }
    blocks.add(_Block(_BlockKind.paragraph, text: buffer.join('\n')));
  }
  if (blocks.isEmpty) {
    blocks.add(_Block(_BlockKind.paragraph, text: source));
  }
  return blocks;
}
