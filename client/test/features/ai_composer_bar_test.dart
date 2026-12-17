import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shtong/features/xboard/ai_composer_bar.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';

import '../helpers/test_app.dart';

/// 方案2第11项：底部文本输入框统一式样。首页与具体应用共用
/// [AiComposerBar]，这里钉住参照图的大胶囊规格：单行高 56、
/// 圆角 28、细描边、柔和阴影、占位 17 号灰色居中、输入后
/// 占位消失；不同场景只换占位文字，框式样完全一致。
void main() {
  Future<TextEditingController> pumpBar(
    WidgetTester tester, {
    required String hintText,
    VoidCallback? onSend,
  }) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      TestApp(
        locale: const Locale('zh'),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: AiComposerBar(
            controller: controller,
            hintText: hintText,
            onSubmitted: (_) => onSend?.call(),
            leading: [
              AiComposerIconButton(
                glyph: AppGlyphs.add,
                label: '更多',
                onTap: () {},
              ),
            ],
            trailing: [
              AiComposerIconButton(
                glyph: AppGlyphs.mic,
                label: '语音输入',
                onTap: () {},
              ),
              AiComposerSendButton(label: '发送', onTap: onSend),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    return controller;
  }

  ShapeDecoration barDecoration(WidgetTester tester) {
    final container = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(AiComposerBar),
            matching: find.byType(Container),
          )
          .first,
    );
    return container.decoration! as ShapeDecoration;
  }

  testWidgets('home capsule matches the reference style', (tester) async {
    var sent = 0;
    final controller = await pumpBar(
      tester,
      hintText: '有问题，随便问',
      onSend: () => sent++,
    );

    // 大胶囊：单行总高 56、圆角 28、细描边、柔和双层阴影。
    expect(tester.getSize(find.byType(AiComposerBar)).height, 56);
    final decoration = barDecoration(tester);
    final shape = decoration.shape as RoundedSuperellipseBorder;
    expect(shape.borderRadius, BorderRadius.circular(28));
    expect(shape.side.width, 1);
    expect(decoration.shadows, hasLength(2));
    expect(decoration.shadows!.first.blurRadius, 20);

    // 占位：灰色、17 号、居中。
    final hint = tester.widget<Text>(find.text('有问题，随便问'));
    expect(hint.textAlign, TextAlign.center);
    expect(hint.style!.fontSize, 17);
    final context = tester.element(find.byType(AiComposerBar));
    expect(hint.style!.color, AiComposerStyle.hintStyle(context).color);
    expect(AiComposerStyle.textStyle(context).fontSize, hint.style!.fontSize);

    // 输入后占位消失，发送钮可点。
    await tester.enterText(find.byType(TextField), '你好');
    await tester.pump();
    expect(find.text('有问题，随便问'), findsNothing);
    expect(controller.text, '你好');
    await tester.tap(find.bySemanticsLabel('发送'));
    expect(sent, 1);
  });

  testWidgets('app capsule keeps its own hint, same style', (tester) async {
    await pumpBar(tester, hintText: '输入要翻译的文字', onSend: () {});
    expect(find.text('输入要翻译的文字'), findsOneWidget);
    expect(tester.getSize(find.byType(AiComposerBar)).height, 56);
    final decoration = barDecoration(tester);
    final shape = decoration.shape as RoundedSuperellipseBorder;
    expect(shape.borderRadius, BorderRadius.circular(28));
    expect(shape.side.width, 1);
    final hint = tester.widget<Text>(find.text('输入要翻译的文字'));
    expect(hint.textAlign, TextAlign.center);
    expect(hint.style!.fontSize, 17);
  });
}
