import 'dart:ui' show SemanticsAction;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  final calls = <String>[];
  setUp(calls.clear);
  Widget scene({
    bool rtl = false,
    bool reduce = false,
    double width = 186,
    bool labels = false,
  }) => MaterialApp(
    home: Scaffold(
      body: Directionality(
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        child: MediaQuery(
          data: MediaQueryData(disableAnimations: reduce),
          child: Center(
            child: SizedBox(
              width: width,
              child: NexioShortcutBar(
                haptics: labels,
                showLabels: labels,
                items: [
                  for (final symbol in [
                    NexioSymbol.edit,
                    NexioSymbol.paste,
                    NexioSymbol.delete,
                  ])
                    NexioShortcut(
                      symbol,
                      symbol.name,
                      labels && symbol == NexioSymbol.paste
                          ? null
                          : () => calls.add(symbol.name),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  testWidgets('dismiss without touching the bar creates no ticker on exit', (
    t,
  ) async {
    for (final labels in [false, true]) {
      await t.pumpWidget(scene(labels: labels, reduce: labels));
      await t.pumpWidget(const SizedBox.shrink());
      expect(t.takeException(), isNull);
    }
  });

  testWidgets('sliding commits the final slot only on release', (t) async {
    await t.pumpWidget(scene());
    expect(t.getSize(find.byType(NexioShortcutBar)), const Size(186, 57));
    final drag = await t.startGesture(t.getCenter(find.byTooltip('delete')));
    await t.pump();
    expect(
      t
          .widget<AnimatedOpacity>(
            find.descendant(
              of: find.byType(NexioShortcutBar),
              matching: find.byType(AnimatedOpacity),
            ),
          )
          .opacity,
      1,
    );
    await drag.moveTo(t.getCenter(find.byTooltip('paste')));
    await t.pumpAndSettle();
    expect(calls, isEmpty);
    await drag.up();
    await t.pumpAndSettle();
    expect(calls, ['paste']);
  });
  testWidgets('outside release, cancel and a second finger do not select', (
    t,
  ) async {
    await t.pumpWidget(scene());
    final point = t.getCenter(find.byTooltip('paste'));
    final drag = await t.startGesture(point);
    final other = await t.startGesture(t.getCenter(find.byTooltip('edit')));
    await other.up();
    await drag.moveBy(const Offset(0, 38));
    await drag.up();
    final next = await t.startGesture(point);
    await next.cancel();
    await t.pumpAndSettle();
    expect(calls, isEmpty);
  });
  testWidgets('edit bar ignores disabled slots and vibrates only on changes', (
    t,
  ) async {
    final haptics = <String>[];
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate')
        haptics.add(call.arguments as String);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await t.pumpWidget(scene(labels: true, width: 258));
    expect(t.getSize(find.byType(NexioShortcutBar)), const Size(258, 56));
    expect(
      t
          .getSemantics(find.bySemanticsLabel('paste'))
          .getSemanticsData()
          .hasAction(SemanticsAction.tap),
      isFalse,
    );
    await t.tap(find.text('paste'));
    final start = t.getCenter(find.text('edit'));
    final end = t.getCenter(find.text('delete'));
    final drag = await t.startGesture(start);
    await t.pumpAndSettle();
    expect(haptics, isEmpty);
    await drag.moveTo(t.getCenter(find.text('paste')));
    await drag.up();
    await t.pumpAndSettle();
    expect(calls, isEmpty);
    final next = await t.startGesture(start);
    await next.moveTo(end);
    await t.pumpAndSettle();
    expect(t.getCenter(find.text('delete')).dx, greaterThan(end.dx));
    await next.up();
    await t.pumpAndSettle();
    expect(t.getCenter(find.text('delete')), end);
    expect(haptics, ['HapticFeedbackType.selectionClick']);
    expect(calls, ['delete']);
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(calls, ['delete', 'delete']);
  });
  testWidgets('compressed RTL bar supports reduced motion and keyboard', (
    t,
  ) async {
    await t.pumpWidget(scene(rtl: true, width: 146, reduce: true));
    expect(
      t.getCenter(find.byTooltip('edit')).dx,
      greaterThan(t.getCenter(find.byTooltip('paste')).dx),
    );
    await t.tap(find.byTooltip('delete'));
    await t.pump();
    expect(calls, ['delete']);
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(calls, ['delete', 'edit']);
    expect(
      t
          .getSemantics(find.bySemanticsLabel('paste'))
          .getSemanticsData()
          .hasAction(SemanticsAction.tap),
      isTrue,
    );
  });
}
