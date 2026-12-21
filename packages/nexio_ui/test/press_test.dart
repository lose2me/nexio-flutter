// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  late int taps, holds;
  setUp(() {
    taps = holds = 0;
  });
  Widget scene({bool disabled = false, bool reduced = false}) => MaterialApp(
    home: Scaffold(
      body: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: ListView(
          children: [
            NexioPress(
              onTap: disabled ? null : () => taps++,
              onLongPress: disabled ? null : () => holds++,
              child: const SizedBox(
                height: 116,
                child: Center(child: Text('Lecture')),
              ),
            ),
            const SizedBox(height: 1200),
          ],
        ),
      ),
    ),
  );
  double scale(WidgetTester t) => t
      .widget<ScaleTransition>(
        find.descendant(
          of: find.byType(NexioPress),
          matching: find.byType(ScaleTransition),
        ),
      )
      .scale
      .value;

  testWidgets(
    'visual response starts on first contact, the gesture still owns activation',
    (t) async {
      await t.pumpWidget(scene());
      final finger = await t.startGesture(const Offset(200, 60));
      await t.pump();
      expect(scale(t), lessThan(1));
      expect(taps, 0);
      await t.pump(const Duration(milliseconds: 50));
      expect(scale(t), closeTo(.97, .006));
      await finger.up();
      await t.pumpAndSettle();
      expect(taps, 1);
      expect(holds, 0);
      expect(scale(t), 1);
    },
  );

  testWidgets('removing a held card releases its pointer and ticker', (
    t,
  ) async {
    await t.pumpWidget(scene());
    final finger = await t.startGesture(const Offset(120, 88));
    await t.pump();
    await t.pumpWidget(const SizedBox.shrink());
    await finger.moveBy(const Offset(100, 0));
    await finger.up();
    expect(taps, 0);
    expect(t.takeException(), isNull);
  });

  testWidgets('cancel, scroll and long press never fire the tap action', (
    t,
  ) async {
    await t.pumpWidget(scene());
    final finger = await t.startGesture(const Offset(120, 88));
    await t.pump();
    await finger.cancel();
    await t.pumpAndSettle();
    expect(scale(t), 1);
    await t.longPress(find.text('Lecture'));
    await t.pumpAndSettle();
    expect(holds, 1);
    expect(taps, 0);
    final scroll = await t.startGesture(const Offset(200, 98));
    await scroll.moveBy(const Offset(0, -35));
    await t.pumpAndSettle();
    expect(scale(t), 1);
    await scroll.up();
    expect(taps, 0);
  });

  testWidgets(
    'reduced motion, disabled and reenabled controls keep their semantics',
    (t) async {
      await t.pumpWidget(scene(reduced: true));
      final finger = await t.startGesture(const Offset(160, 80));
      await t.pump(const Duration(milliseconds: 60));
      expect(scale(t), 1);
      await finger.up();
      expect(taps, 1);
      await t.pumpWidget(scene());
      final contact = await t.startGesture(const Offset(200, 60));
      await t.pump();
      await t.pumpWidget(scene(disabled: true));
      await contact.up();
      await t.pumpWidget(scene());
      await t.pumpAndSettle();
      expect(scale(t), 1);
      await t.tap(find.text('Lecture'));
      await t.pumpAndSettle();
      expect(taps, 2);
      await t.pumpWidget(scene(disabled: true));
      await t.pumpWidget(const SizedBox.shrink());
      await t.pumpWidget(scene(disabled: true));
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
}
