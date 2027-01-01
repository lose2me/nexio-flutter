// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  test('rebuilding unchanged title settings keeps the scroll position', () {
    ScrollBehavior bar(double extent, {bool reduce = false}) =>
        const ScrollBehavior().copyWith(
          physics: NexioCollapsiblePhysics(
            extent: extent,
            reduceMotion: reduce,
            parent: const BouncingScrollPhysics(),
          ),
        );
    final initial = bar(45);
    expect(bar(45).shouldNotify(initial), isFalse);
    expect(bar(72).shouldNotify(initial), isTrue);
    expect(bar(45, reduce: true).shouldNotify(initial), isTrue);
  });

  test(
    'the title settles after inertia and keeps the parent fling and bounce',
    () {
      const parent = BouncingScrollPhysics();
      const physics = NexioCollapsiblePhysics(extent: 45, parent: parent);
      FixedScrollMetrics at(double pixels, {double max = 740}) =>
          FixedScrollMetrics(
            minScrollExtent: 0,
            maxScrollExtent: max,
            pixels: pixels,
            viewportDimension: 640,
            axisDirection: AxisDirection.down,
            devicePixelRatio: 2,
          );
      for (final offset in [0.0, 45.0, 112.0]) {
        expect(physics.createBallisticSimulation(at(offset), 0), isNull);
      }
      for (final offset in [9.0, 22.5, 36.0]) {
        final snap = physics.createBallisticSimulation(at(offset), 0)!;
        expect(snap.x(0), closeTo(offset, .01));
        expect(snap.x(.06), inExclusiveRange(0.0, 45.0));
        expect(snap.x(1), offset < 22.5 ? 0 : 45);
      }
      expect(physics.createBallisticSimulation(at(16, max: 20), 0)!.x(1), 20);
      for (final (offset, speed) in [
        (-12.0, 0.0),
        (20.0, 670.0),
        (126.0, -350.0),
      ]) {
        final fromParent = parent.createBallisticSimulation(at(offset), speed)!;
        final actual = physics.createBallisticSimulation(at(offset), speed)!;
        expect(actual.x(.09), closeTo(fromParent.x(.09), .001));
      }
      const reduced = NexioCollapsiblePhysics(extent: 45, reduceMotion: true);
      final instant = reduced
          .applyTo(parent)
          .createBallisticSimulation(at(25), 0)!;
      expect(instant.x(0), 45);
      expect(instant.isDone(0), isTrue);
    },
  );

  Future<void> show(
    WidgetTester tester,
    double fraction, {
    bool reduce = false,
  }) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(disableAnimations: reduce),
          child: SizedBox(
            width: 360,
            height: 96 - fraction * 44,
            child: NexioCollapsibleTitle(
              'Schedule',
              collapsedFraction: fraction,
            ),
          ),
        ),
      ),
    ),
  );
  testWidgets(
    'large title fades before the compact label springs upward and releases its filter',
    (t) async {
      await show(t, 0);
      expect(t.getTopLeft(find.text('Schedule')).dx, 28);
      expect(find.byType(ImageFiltered), findsNothing);
      await show(t, .24);
      expect(find.byType(ImageFiltered), findsOneWidget);
      await show(t, .41);
      expect(find.text('Schedule'), findsNothing);
      await show(t, .46);
      await t.pump(const Duration(milliseconds: 65));
      expect(t.getCenter(find.text('Schedule')).dy, greaterThan(26));
      expect(find.byType(ImageFiltered), findsOneWidget);
      await show(t, 1);
      await t.pumpAndSettle();
      expect(t.getCenter(find.text('Schedule')), const Offset(180, 26));
      expect(find.byType(ImageFiltered), findsNothing);
      await show(t, 0);
      await t.pumpAndSettle();
      expect(find.text('Schedule'), findsOneWidget);
      expect(find.byType(ImageFiltered), findsNothing);
    },
  );

  testWidgets('reduced motion switches immediately without an empty interval', (
    t,
  ) async {
    await show(t, .41, reduce: true);
    expect(t.getTopLeft(find.text('Schedule')).dx, 28);
    await show(t, .45, reduce: true);
    expect(t.getCenter(find.text('Schedule')), const Offset(180, 26));
    expect(find.byType(ImageFiltered), findsNothing);
  });
}
