// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  late ScrollController left, right;
  late Animation<double> progress;

  setUp(() {
    left = ScrollController();
    right = ScrollController(initialScrollOffset: 120);
    addTearDown(left.dispose);
    addTearDown(right.dispose);
  });

  testWidgets('an empty viewport can unmount before the first scroll report', (
    t,
  ) async {
    await t.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(),
        child: NexioTopBarMaterial(child: SizedBox.shrink()),
      ),
    );
    await t.pumpWidget(const SizedBox.shrink());
    expect(t.takeException(), isNull);
  });

  Widget page({
    bool active = false,
    bool both = false,
    bool reduce = false,
    bool horizontal = false,
    bool remove = false,
    double threshold = 10,
    double backgroundOffset = 0,
  }) => Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: MediaQueryData(disableAnimations: reduce),
      child: NexioTopBarMaterial(
        threshold: threshold,
        backgroundOffset: backgroundOffset,
        child: Stack(
          children: [
            Row(
              children: [
                Expanded(
                  child: NexioTopBarScroll(
                    active: !active || both,
                    child: SingleChildScrollView(
                      controller: left,
                      child: const SizedBox(height: 1800),
                    ),
                  ),
                ),
                if (!remove)
                  Expanded(
                    child: NexioTopBarScroll(
                      active: active || both,
                      child: ListView(
                        scrollDirection: horizontal
                            ? Axis.horizontal
                            : Axis.vertical,
                        controller: right,
                        children: const [SizedBox(width: 1600, height: 1800)],
                      ),
                    ),
                  ),
              ],
            ),
            Builder(
              builder: (context) {
                progress = NexioTopBarMaterial.progressOf(context);
                return FadeTransition(
                  opacity: progress,
                  child: const SizedBox(),
                );
              },
            ),
          ],
        ),
      ),
    ),
  );

  testWidgets('the bar remembers a covered list while its overlay scrolls', (
    t,
  ) async {
    await t.pumpWidget(page());
    await t.pumpAndSettle();
    expect(progress.value, 0);
    await t.pumpWidget(page(backgroundOffset: 35));
    await t.pumpAndSettle();
    expect(progress.value, 1);
    left.jumpTo(40);
    await t.pumpAndSettle();
    await t.pumpWidget(page(backgroundOffset: 10));
    await t.pumpAndSettle();
    expect(progress.value, 1);
    left.jumpTo(0);
    await t.pumpAndSettle();
    expect(progress.value, 0);
  });

  testWidgets(
    'restored scroll metrics set the first frame without playing a spring',
    (t) async {
      await t.pumpWidget(page(active: true));
      await t.pump();
      expect(progress.value, 1);
      right.jumpTo(10);
      await t.pump();
      await t.pump(const Duration(milliseconds: 110));
      expect(progress.value, inExclusiveRange(0, 1));
      await t.pumpAndSettle();
      expect(progress.value, 0);
    },
  );

  testWidgets(
    'threshold, interruption and reverse use a single stable animation',
    (t) async {
      await t.pumpWidget(page());
      await t.pumpAndSettle();
      final initial = progress;
      expect(initial.value, 0);
      left.jumpTo(10);
      await t.pumpAndSettle();
      expect(progress.value, 0);
      left.jumpTo(11);
      await t.pump();
      await t.pump(const Duration(milliseconds: 130));
      final mid = progress.value;
      expect(mid, inExclusiveRange(.25, .6));
      left.jumpTo(0);
      expect(progress.value, closeTo(mid, .001));
      await t.pumpAndSettle();
      expect(progress, same(initial));
      expect(progress.value, 0);
    },
  );

  testWidgets(
    'inactive neighbours do not affect the bar, multiple visible lists cooperate',
    (t) async {
      await t.pumpWidget(page());
      await t.pumpAndSettle();
      expect(progress.value, 0);
      await t.pumpWidget(page(active: true));
      await t.pumpAndSettle();
      expect(progress.value, 1);
      await t.pumpWidget(page(both: true));
      left.jumpTo(85);
      right.jumpTo(0);
      await t.pumpAndSettle();
      expect(progress.value, 1);
      right.jumpTo(35);
      left.jumpTo(0);
      await t.pumpAndSettle();
      expect(progress.value, 1);
      await t.pumpWidget(page(remove: true));
      await t.pumpAndSettle();
      expect(progress.value, 0);
    },
  );

  testWidgets(
    'horizontal motion is ignored, reduced motion and changing the threshold settle immediately',
    (t) async {
      await t.pumpWidget(page(both: true, horizontal: true, reduce: true));
      await t.pumpAndSettle();
      right.jumpTo(225);
      expect(progress.value, 0);
      left.jumpTo(55);
      expect(progress.value, 1);
      await t.pumpWidget(
        page(both: true, horizontal: true, reduce: true, threshold: 70),
      );
      expect(progress.value, 0);
      expect(t.takeException(), isNull);
    },
  );
}
