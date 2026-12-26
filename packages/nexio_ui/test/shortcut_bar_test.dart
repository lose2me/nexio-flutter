import 'dart:ui' show SemanticsAction;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  final calls = <String>[];
  setUp(calls.clear);
  Widget scene({bool rtl = false, bool reduce = false, double width = 186}) =>
      MaterialApp(
        home: Scaffold(
          body: Directionality(
            textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
            child: MediaQuery(
              data: MediaQueryData(disableAnimations: reduce),
              child: Center(
                child: SizedBox(
                  width: width,
                  child: NexioShortcutBar(
                    haptics: false,
                    items: [
                      for (final symbol in [
                        NexioSymbol.edit,
                        NexioSymbol.paste,
                        NexioSymbol.delete,
                      ])
                        NexioShortcut(
                          symbol,
                          symbol.name,
                          () => calls.add(symbol.name),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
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
