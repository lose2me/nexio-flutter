// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

final mark = find.descendant(
  of: find.byType(NexioSheetHandle),
  matching: find.byType(Container),
);

double scale(WidgetTester t) =>
    t.renderObject<RenderBox>(mark).getTransformTo(null).storage[0];

double opacity(WidgetTester t) =>
    (t.widget<Container>(mark).decoration! as ShapeDecoration).color!.a;

Future<void> show(
  WidgetTester t, {
  bool reduce = false,
  GestureDragUpdateCallback? onMove,
}) => t.pumpWidget(
  MaterialApp(
    home: Scaffold(
      body: MediaQuery(
        data: MediaQueryData(disableAnimations: reduce),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onVerticalDragUpdate: onMove,
          child: const NexioSheetHandle(),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('the whole top strip responds without stealing a vertical drag', (
    t,
  ) async {
    double dy = 0;
    await show(t, onMove: (d) => dy += d.delta.dy);
    expect(t.getSize(mark), const Size(45, 4));
    expect(t.getSize(find.byType(NexioSheetHandle)), const Size(800, 22));
    expect(t.getCenter(mark), const Offset(400, 11));
    expect(opacity(t), .20);
    final touch = await t.startGesture(const Offset(60, 18));
    await t.pump();
    expect(opacity(t), .35);
    await t.pump(const Duration(milliseconds: 50));
    expect(scale(t), allOf(greaterThan(1.0), lessThan(1.04)));
    await touch.moveBy(const Offset(0, 35));
    await t.pump(const Duration(milliseconds: 50));
    expect(scale(t), closeTo(1.04, .00001));
    await touch.moveBy(const Offset(0, 48));
    expect(dy, greaterThan(0));
    await touch.up();
    await t.pump();
    expect(opacity(t), .20);
    await t.pump(const Duration(milliseconds: 110));
    expect(scale(t), greaterThan(1));
    await t.pump(const Duration(milliseconds: 40));
    expect(scale(t), closeTo(1, .00001));
  });

  testWidgets('release follows the last pointer even after a cancellation', (
    t,
  ) async {
    await show(t);
    final a = await t.startGesture(const Offset(238, 1), pointer: 1);
    final b = await t.startGesture(const Offset(612, 21), pointer: 2);
    await t.pumpAndSettle();
    await a.up();
    await t.pumpAndSettle();
    expect(opacity(t), .35);
    expect(scale(t), closeTo(1.04, .00001));
    await b.cancel();
    await t.pumpAndSettle();
    expect(opacity(t), .20);
    expect(scale(t), closeTo(1, .00001));
  });

  testWidgets('reduced motion retains color feedback without scaling', (
    t,
  ) async {
    await show(t, reduce: true);
    final g = await t.startGesture(t.getCenter(mark));
    await t.pumpAndSettle();
    expect(opacity(t), .35);
    expect(scale(t), 1);
    await g.cancel();
    await t.pumpAndSettle();
    expect(opacity(t), .20);
    expect(scale(t), 1);
  });
}
