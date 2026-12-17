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
    this.onSync,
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

  /// 方案2第10项：顶部中间「同步」按钮。宿主拉最新模型目录
  /// （只读接口、不扣费）并以新目录重建本面板；null 不显示。
  final Future<void> Function()? onSync;

  @override
  State<AiModelPickerPanel> createState() => _AiModelPickerPanelState();
}

class _AiModelPickerPanelState extends State<AiModelPickerPanel> {
  final _searchController = TextEditingController();
  var _syncing = false;
  String? _syncStatus;
  var _syncFailed = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _sync() async {
    final onSync = widget.onSync;
    if (onSync == null || _syncing) return;
    setState(() {
      _syncing = true;
      _syncStatus = null;
      _syncFailed = false;
    });
    try {
      await onSync();
      if (!mounted) return;
      setState(() {
        _syncing = false;
        _syncStatus = '已同步最新模型';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _syncing = false;
        _syncFailed = true;
        _syncStatus = '同步失败，请检查网络后重试';
      });
    }
  }

  Widget _syncButton(BuildContext context) {
    return Semantics(
      button: true,
      label: localizeZh('同步'),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _syncing ? null : () => _sync(),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: ShapeDecoration(
            color: context.colorScheme.surfaceContainer,
            shape: AppShape.all(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GlyphIcon(
                AppGlyphs.sync,
                size: 15,
                color: _syncing
                    ? context.colorScheme.onSurfaceVariant
                    : context.colorScheme.primary,
              ),
              const SizedBox(width: 4),
              Text(
                localizeZh(_syncing ? '同步中' : '同步'),
                style:
                    AppTextStyle.custom(
                      context,
                      size: 13,
                      leading: 17,
                      weight: FontWeight.w600,
                    ).copyWith(
                      color: _syncing
                          ? context.colorScheme.onSurfaceVariant
                          : context.colorScheme.primary,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.custom(
                    context,
                    size: 15,
                    leading: 19,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
              if (widget.onSync != null) ...[
                _syncButton(context),
                const Expanded(child: SizedBox.shrink()),
              ],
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
        if (_syncStatus != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 2),
            child: Text(
              localizeZh(_syncStatus!),
              textAlign: TextAlign.center,
              style: AppTextStyle.custom(context, size: 12, leading: 16)
                  .copyWith(
                    color: _syncFailed
                        ? context.colorScheme.warning
                        : context.colorScheme.primary,
                  ),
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
                if (!widget.groups.any((group) => group.items.any(matches)))
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 24,
                    ),
                    child: Text(
                      localizeZh(
                        query.isEmpty ? '暂无可用模型，点上方「同步」刷新' : '没有匹配的模型',
                      ),
                      textAlign: TextAlign.center,
                      style: AppTextStyle.custom(
                        context,
                        size: 13,
                        leading: 18,
                      ).copyWith(color: context.colorScheme.onSurfaceVariant),
                    ),
                  ),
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

/// 顶部下拉框（方案2第4项修复）：具体应用的模型选择此前把裸
/// [AiModelPickerPanel] 直接塞进浮动对话框路由——无底色、无
/// 居中、无限高，面板透明铺满整屏压在应用页上。统一套此框：
/// 顶部居中、实底、限宽限高，与首页下拉同一样式。
class AiModelPickerFrame extends StatelessWidget {
  const AiModelPickerFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          context.listInsets.margin,
          56,
          context.listInsets.margin,
          16,
        ),
        child: Container(
          constraints: BoxConstraints(
            maxWidth: 560,
            maxHeight: MediaQuery.sizeOf(context).height * 0.72,
          ),
          decoration: ShapeDecoration(
            color: context.colorScheme.surface,
            shape: RoundedSuperellipseBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: context.colorScheme.outlineVariant),
            ),
            shadows: [
              BoxShadow(
                color: const Color(0xff000000).withValues(alpha: 0.25),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: child,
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
