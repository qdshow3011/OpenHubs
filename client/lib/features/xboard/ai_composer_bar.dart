import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// 方案2第11项：全 App 底部文本输入框统一式样（参照
/// 输入框参照图-20261217，ChatGPT 式大胶囊框）。
///
/// 首页对话与各具体应用的底部输入框都走 [AiComposerBar]，框的
/// 大小、凹凸阴影描边、文字大小色彩只在这里定一份，各页只给
/// 占位文字（保留各场景原意）、左右按钮与发送动作，避免各页
/// 式样漂移：白色大胶囊（暗色下用高一阶的表面色）、细描边、
/// 柔和投影，左侧按钮、中间灰色占位居中、右侧按钮；输入文字
/// 与占位同为 body 17 号，占位灰色、输入为正文色。
abstract final class AiComposerStyle {
  /// 胶囊圆角：单行高 56 时即全胶囊，多行增高时保持同圆角。
  static const radius = 28.0;

  /// 输入行最小高（与两侧图标同高，单行时文字上下居中）。
  static const rowMinHeight = 44.0;

  /// 胶囊内边距：左右 8 让图标中心距边约 30，上下 5 凑足
  /// 单行总高 56，与参照图的大胶囊比例一致。
  static const padding = EdgeInsets.fromLTRB(8, 5, 8, 5);

  /// 两侧图标的点按区与字形大小（参照图的 + 与麦克风）。
  static const iconBox = 44.0;
  static const iconSize = 27.0;

  /// 发送钮：蓝色圆钮内白色上箭头。
  static const sendBox = 40.0;
  static const sendIconSize = 24.0;
  static const sendColor = Color(0xff0a84ff);

  /// 胶囊底色：亮色纯白（参照图），暗色用高一阶表面色，
  /// 与页面底色拉开一层。
  static Color fillColor(BuildContext context) {
    final scheme = context.colorScheme;
    return scheme.brightness == Brightness.dark
        ? scheme.surfaceContainerHigh
        : scheme.surface;
  }

  /// 胶囊描边与凹凸阴影：细描边 + 一层柔和投影 + 一层贴边
  /// 浅影，做出参照图轻微浮起的凹凸感，不用旧版的重阴影。
  static ShapeDecoration decoration(BuildContext context) {
    return ShapeDecoration(
      color: fillColor(context),
      shape: RoundedSuperellipseBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: context.colorScheme.outlineVariant, width: 1),
      ),
      shadows: [
        BoxShadow(
          color: const Color(0xff000000).withValues(alpha: 0.10),
          blurRadius: 20,
          offset: const Offset(0, 6),
        ),
        BoxShadow(
          color: const Color(0xff000000).withValues(alpha: 0.04),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ],
    );
  }

  /// 输入文字式样：body 17 号正文色。
  static TextStyle textStyle(BuildContext context) =>
      AppTextStyle.body.of(context);

  /// 占位文字式样：与输入同大小，灰色。
  static TextStyle hintStyle(BuildContext context) => AppTextStyle.body
      .of(context)
      .copyWith(color: context.colorScheme.onSurfaceVariant);
}

/// 点文本输入框与键盘外任意处立即隐藏键盘：挂在页面最外层
/// 监听按下，命中当前聚焦的输入框本身才保留键盘，其余位置
/// （内容区、空白、标题、按钮）一律收起，不拦其它操作。
void aiDismissKeyboardOnTapOutside(PointerDownEvent event) {
  final focus = FocusManager.instance.primaryFocus;
  if (focus == null || !focus.hasFocus) return;
  final renderObject = focus.context?.findRenderObject();
  if (renderObject is RenderBox && renderObject.hasSize) {
    final local = renderObject.globalToLocal(event.position);
    if ((Offset.zero & renderObject.size).contains(local)) return;
  }
  focus.unfocus();
}

/// 底部胶囊输入框本体。只画框与输入行；外层定位（距底栏/
/// 键盘的间距）由各页原有逻辑负责，不在这里改。
class AiComposerBar extends StatelessWidget {
  const AiComposerBar({
    super.key,
    required this.controller,
    required this.hintText,
    this.onSubmitted,
    this.leading = const [],
    this.trailing = const [],
    this.header,
  });

  final TextEditingController controller;

  /// 占位文字：各场景保留原意，式样/大小/色彩/居中统一。
  final String hintText;
  final ValueChanged<String>? onSubmitted;

  /// 左侧按钮（如首页的 +、应用页的拍照/上传），用
  /// [AiComposerIconButton] 保持大小一致。
  final List<Widget> leading;

  /// 右侧按钮（如麦克风、[AiComposerSendButton]）。
  final List<Widget> trailing;

  /// 胶囊内输入行上方的内容（附件预览、已激活工具小签等），
  /// 无则胶囊就是参照图的单行大胶囊。
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AiComposerStyle.padding,
      decoration: AiComposerStyle.decoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          ?header,
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              ...leading,
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AiComposerStyle.rowMinHeight,
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      TextField(
                        controller: controller,
                        keyboardType: TextInputType.multiline,
                        textInputAction: TextInputAction.send,
                        textAlign: TextAlign.left,
                        textAlignVertical: TextAlignVertical.center,
                        style: AiComposerStyle.textStyle(context),
                        minLines: 1,
                        maxLines: 5,
                        decoration: const InputDecoration.collapsed(
                          hintText: null,
                        ),
                        onSubmitted: onSubmitted,
                      ),
                      // 占位居中叠放：TextField 自带 hint 只能左对齐，
                      // 参照图与既定口径都是占位居中、输入后左对齐。
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: controller,
                        builder: (context, value, _) {
                          if (value.text.isNotEmpty || hintText.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          return IgnorePointer(
                            child: Text(
                              hintText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: AiComposerStyle.hintStyle(context),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              ...trailing,
            ],
          ),
        ],
      ),
    );
  }
}

/// 胶囊两侧的裸图标按钮（+、麦克风、拍照等），大小统一。
class AiComposerIconButton extends StatelessWidget {
  const AiComposerIconButton({
    super.key,
    required this.glyph,
    required this.label,
    required this.onTap,
    this.color,
  });

  final Glyph glyph;
  final String label;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: AiComposerStyle.iconBox,
          height: AiComposerStyle.iconBox,
          child: Center(
            child: GlyphIcon(
              glyph,
              size: AiComposerStyle.iconSize,
              color: color,
            ),
          ),
        ),
      ),
    );
  }
}

/// 胶囊右侧发送钮：蓝色圆钮 + 白色上箭头；不可用时灰底灰箭头
/// （具体应用忙碌时保持可见，首页有内容时才出现）。
class AiComposerSendButton extends StatelessWidget {
  const AiComposerSendButton({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;

  /// 为 null 时呈灰色不可用态。
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: AiComposerStyle.sendBox,
          height: AiComposerStyle.sendBox,
          margin: const EdgeInsets.only(bottom: 2),
          decoration: ShapeDecoration(
            color: enabled
                ? AiComposerStyle.sendColor
                : context.colorScheme.surfaceContainerHigh,
            shape: AppShape.all(AiComposerStyle.sendBox / 2),
          ),
          child: Center(
            child: GlyphIcon(
              AppGlyphs.arrowUp,
              size: AiComposerStyle.sendIconSize,
              color: enabled
                  ? const Color(0xffffffff)
                  : context.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
