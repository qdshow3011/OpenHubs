import 'package:shtong/common/common.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

/// One selectable model row in [AiModelPickerPanel].
class AiModelPickerItem {
  const AiModelPickerItem({
    required this.id,
    required this.name,
    this.note = '',
    this.enabled = true,
  });

  final String id;
  final String name;

  /// Trailing hint such as a price; empty hides it.
  final String note;
  final bool enabled;
}

/// A titled group of model rows （顶级/开源/免费）.
class AiModelPickerGroup {
  const AiModelPickerGroup({required this.title, required this.items});

  final String title;
  final List<AiModelPickerItem> items;
}

/// Shared model picker （方案一第15项）: 首页与具体应用页同一样式，
/// 顶部有关闭按钮，文字比旧版缩小一号。The host owns presentation
/// (dialog on app pages, dropdown panel on 首页） and what picking
/// does; this panel only lists, searches and reports.
class AiModelPickerPanel extends StatefulWidget {
  const AiModelPickerPanel({
    super.key,
    required this.groups,
    required this.selectedId,
    required this.onPick,
    required this.onClose,
    this.title = '选择模型',
    this.searchable = false,
    this.onDisabledTap,
    this.selectedIds = const {},
    this.footer,
  });

  final List<AiModelPickerGroup> groups;
  final String? selectedId;

  /// 多选口径（如密钥可用模型）：与 [selectedId] 并列判选中，
  /// 点按只回报、由宿主切换并决定何时关闭。
  final Set<String> selectedIds;
  final void Function(String modelId) onPick;
  final VoidCallback onClose;
  final String title;
  final bool searchable;
  final void Function(AiModelPickerItem item)? onDisabledTap;

  /// 列表下方固定操作（如恢复最便宜、确定），样式由宿主给。
  final Widget? footer;

  @override
  State<AiModelPickerPanel> createState() => _AiModelPickerPanelState();
}

class _AiModelPickerPanelState extends State<AiModelPickerPanel> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    bool matches(AiModelPickerItem item) =>
        query.isEmpty || item.name.toLowerCase().contains(query);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 8, 2),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  localizeZh(widget.title),
                  style: AppTextStyle.custom(
                    context,
                    size: 15,
                    leading: 19,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: localizeZh('关闭'),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onClose,
                  child: const SizedBox(
                    width: 36,
                    height: 36,
                    child: Center(child: GlyphIcon(AppGlyphs.close, size: 18)),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (widget.searchable)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: ShapeDecoration(
                color: context.colorScheme.surfaceContainer,
                shape: AppShape.all(19),
              ),
              child: Row(
                children: [
                  GlyphIcon(
                    AppGlyphs.search,
                    size: 16,
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      autocorrect: false,
                      style: AppTextStyle.custom(
                        context,
                        size: 14,
                        leading: 18,
                      ),
                      decoration: InputDecoration.collapsed(
                        hintText: localizeZh('搜索模型'),
                        hintStyle: AppTextStyle.custom(
                          context,
                          size: 14,
                          leading: 18,
                        ).copyWith(color: context.colorScheme.onSurfaceVariant),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ),
            ),
          ),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final group in widget.groups)
                  if (group.items.any(matches)) ...[
                    if (group.title.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
                        child: Text(
                          localizeZh(group.title),
                          style:
                              AppTextStyle.custom(
                                context,
                                size: 11,
                                leading: 14,
                              ).copyWith(
                                color: context.colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ),
                    for (final item in group.items)
                      if (matches(item)) _row(context, item),
                  ],
                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
        ?widget.footer,
      ],
    );
  }

  Widget _row(BuildContext context, AiModelPickerItem item) {
    final selected =
        item.id == widget.selectedId || widget.selectedIds.contains(item.id);
    return Semantics(
      button: true,
      label: item.name,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (!item.enabled) {
            widget.onDisabledTap?.call(item);
            return;
          }
          widget.onPick(item.id);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              SizedBox(
                width: 22,
                child: selected
                    ? GlyphIcon(
                        AppGlyphs.checkCircle,
                        size: 17,
                        color: context.colorScheme.primary,
                      )
                    : null,
              ),
              Expanded(
                child: Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      AppTextStyle.custom(
                        context,
                        size: 14,
                        leading: 18,
                        weight: selected ? FontWeight.w600 : FontWeight.w400,
                      ).copyWith(
                        color: item.enabled
                            ? context.colorScheme.onSurface
                            : context.colorScheme.onSurfaceVariant.withValues(
                                alpha: 0.45,
                              ),
                      ),
                ),
              ),
              if (item.note.isNotEmpty)
                Flexible(
                  child: Text(
                    item.note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: AppTextStyle.custom(
                      context,
                      size: 11,
                      leading: 14,
                    ).copyWith(color: context.colorScheme.onSurfaceVariant),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared history row （方案一第9/14项）: 首页历史与具体应用历史同
/// 一样式，行距比旧版缩小（标题 16/19、副标题 12/15、上下内距 8）。
class AiHistoryRow extends StatelessWidget {
  const AiHistoryRow({
    super.key,
    required this.title,
    this.subtitle = '',
    this.selected = false,
    this.onTap,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: selected
            ? ShapeDecoration(
                color: context.colorScheme.surfaceContainerHigh,
                shape: AppShape.all(14),
              )
            : null,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.custom(
                      context,
                      size: 16,
                      leading: 19,
                      weight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyle.custom(
                        context,
                        size: 12,
                        leading: 15,
                      ).copyWith(color: context.colorScheme.onSurfaceVariant),
                    ),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}
