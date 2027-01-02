// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  test(
    'NexioUI enter curve starts slowly and joins the power curve smoothly',
    () {
      const c = NexioPageSlide.enterCurve;
      expect(c.transform(0), 0);
      expect(c.transform(1), 1);
      expect(c.transform(.01), lessThan(.002));
      expect(c.transform(.5), closeTo(.955806, .000001));
      const h = .00001;
      final left = (c.transform(.48) - c.transform(.48 - h)) / h;
      final right = (c.transform(.48 + h) - c.transform(.48)) / h;
      expect(left, closeTo(right, .0001));
    },
  );

  test(
    'page flight shares timing, interrupts continuously and settles exactly',
    () {
      final enter = NexioPageSlide.flight(0, open: true)!;
      expect(enter.isDone(.599), isFalse);
      expect(enter.isDone(.6), isTrue);
      expect(enter.x(.6), 1);
      expect(enter.dx(.3), greaterThan(0));
      expect(
        enter.x(.15),
        closeTo(NexioPageSlide.enterCurve.transform(.25), 1e-8),
      );
      final back = NexioPageSlide.flight(1, open: false)!;
      expect(back.isDone(.319), isFalse);
      expect(back.isDone(.32), isTrue);
      expect(back.x(.32), 0);
      expect(back.dx(.16), lessThan(0));
      for (final value in [.00001, .05, .48, .92, .9999]) {
        final reverse = NexioPageSlide.flight(value, open: false)!;
        final restore = NexioPageSlide.flight(value, open: true)!;
        expect(reverse.x(0), value);
        expect(restore.x(0), value);
        expect(reverse.isDone(.099), isFalse);
        expect(restore.isDone(.199), isFalse);
        expect(reverse.x(.05), inInclusiveRange(0, value));
        expect(restore.x(.05), inInclusiveRange(value, 1));
      }
    },
  );

  testWidgets('interrupt, reverse and resume from the original curve', (
    t,
  ) async {
    final p = AnimationController(vsync: t);
    addTearDown(p.dispose);
    NexioPageSlide.settle(p, open: true);
    await t.pump();
    await t.pump(const Duration(milliseconds: 150));
    final quarter = NexioPageSlide.enterCurve.transform(.25);
    expect(p.value, closeTo(quarter, .00001));
    NexioPageSlide.settle(p, open: false);
    await t.pump();
    expect(p.value, closeTo(quarter, .00001));
    await t.pump(const Duration(milliseconds: 85));
    expect(p.value, inExclusiveRange(0, quarter));
    p.value = quarter;
    NexioPageSlide.settle(p, open: true);
    await t.pump();
    await t.pump(const Duration(milliseconds: 150));
    expect(p.value, closeTo(NexioPageSlide.enterCurve.transform(.5), .002));
    await t.pumpAndSettle();
    expect(p.value, 1);
    NexioPageSlide.settle(p, open: false, reduced: true);
    expect(p.value, 0);
    expect(p.isAnimating, isFalse);
  });

  for (final dir in TextDirection.values) {
    testWidgets('pages slide relative to the panel and keep state ($dir)', (
      t,
    ) async {
      const back = ValueKey('list'), front = ValueKey('detail');
      final controller = AnimationController(vsync: t);
      addTearDown(controller.dispose);
      var builds = 0;
      await t.pumpWidget(
        Directionality(
          textDirection: dir,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 320,
              height: 560,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  NexioPageSlide.behind(
                    progress: controller,
                    child: Builder(
                      builder: (_) {
                        builds++;
                        return const SizedBox(key: back);
                      },
                    ),
                  ),
                  NexioPageSlide(
                    progress: controller,
                    child: const SizedBox(key: front),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      final sign = dir == TextDirection.ltr ? 1 : -1;
      double x(Key key) => t.getTopLeft(find.byKey(key)).dx;
      expect(x(back), 0);
      expect(x(front), sign * 320);
      controller.value = .5;
      await t.pump();
      expect(x(back), closeTo(sign * -38.4, .001));
      expect(x(front), sign * 160);
      ClipRSuperellipse frontClip() => t.widget<ClipRSuperellipse>(
        find.ancestor(
          of: find.byKey(front),
          matching: find.byType(ClipRSuperellipse),
        ),
      );
      expect(frontClip().clipBehavior, Clip.antiAlias);
      expect(frontClip().borderRadius, BorderRadius.circular(20));
      expect(
        t.widget<ColoredBox>(find.byType(ColoredBox)).color.a,
        closeTo(.21, .001),
      );
      controller.value = 1;
      await t.pump();
      expect(x(front), 0);
      expect(frontClip().clipBehavior, Clip.none);
      expect(find.byKey(back), findsNothing);
      controller.value = 0;
      await t.pump();
      expect(x(back), 0);
      expect(builds, 1);
    });
  }
}
