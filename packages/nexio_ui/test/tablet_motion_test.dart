import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  testWidgets('leaving a page without moving the rail never starts a ticker', (
    t,
  ) async {
    await t.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(),
        child: NexioTabletMotion(
          expanded: false,
          docked: false,
          itemCount: 3,
          builder: (_, _) => const SizedBox(),
        ),
      ),
    );
    await t.pumpWidget(const SizedBox());
    expect(t.takeException(), isNull);
  });

  testWidgets('width, capsule and item springs keep one page layout', (
    t,
  ) async {
    late NexioTabletFrame frame;
    var builds = 0;
    Future<void> pose(
      bool expanded,
      bool docked, {
      bool reduce = false,
      int count = 3,
    }) => t.pumpWidget(
      MediaQuery(
        data: MediaQueryData(disableAnimations: reduce),
        child: NexioTabletMotion(
          expanded: expanded,
          docked: docked,
          itemCount: count,
          builder: (_, motion) {
            builds++;
            return ValueListenableBuilder(
              valueListenable: motion,
              builder: (_, value, _) {
                frame = value;
                return const SizedBox();
              },
            );
          },
        ),
      ),
    );
    await pose(false, false);
    expect(frame.expansion, 0);
    await pose(true, false);
    await t.pump(const Duration(milliseconds: 100));
    expect(frame.expansion, closeTo(.594, .01));
    expect(frame.slide, 0);
    await t.pumpAndSettle();
    expect(frame.expansion, 1);
    expect(builds, 2);
    await pose(true, true);
    await t.pump(const Duration(milliseconds: 80));
    expect(frame.item(2), greaterThan(frame.item(1)));
    expect(frame.item(1), greaterThan(frame.item(0)));
    expect(frame.shape, greaterThan(frame.slide));
    expect(frame.lift, greaterThan(frame.shape));
    final midway = frame;
    await pose(true, false);
    expect(frame.slide, closeTo(midway.slide, .001));
    expect(frame.lift, closeTo(midway.lift, .001));
    expect(frame.item(1), closeTo(midway.item(1), .001));
    await t.pump(const Duration(milliseconds: 320));
    expect(frame.landing, inExclusiveRange(0, 1));
    await t.pumpAndSettle();
    expect(frame.landing, 0);
    expect(frame.slide, 0);
    expect(builds, 4);

    // Reverse as the bottom edge lands. The first frame must preserve
    // the panel height, including the small overshoot.
    await pose(true, true);
    await t.pumpAndSettle();
    await pose(true, false);
    await t.pump(const Duration(milliseconds: 420));
    final bounce = frame.landing;
    expect(bounce, closeTo(1, .001));
    await pose(true, true);
    await t.pump(const Duration(milliseconds: 8));
    expect(frame.landing, closeTo(bounce, .03));
    await t.pumpAndSettle();
    expect(frame.landing, 0);
    await pose(true, false);
    await t.pump(const Duration(milliseconds: 780));
    expect(frame.lift, 0);
    expect(frame.landing, 0);
    expect(t.binding.transientCallbackCount, 0);
    await pose(true, true);
    await t.pump(const Duration(milliseconds: 65));
    await pose(true, true, reduce: true);
    expect(frame.slide, 1);
    expect(frame.item(0), 1);
    expect(t.binding.transientCallbackCount, 0);
    await pose(false, false, reduce: true);
    expect(frame.slide, 0);
    expect(frame.expansion, 0);
    await pose(true, true);
    await t.pump(const Duration(milliseconds: 60));
    await pose(true, true, count: 2);
    expect(frame.item(1), 1);
    expect(frame.slide, 1);
    expect(t.binding.transientCallbackCount, 0);
  });
}
