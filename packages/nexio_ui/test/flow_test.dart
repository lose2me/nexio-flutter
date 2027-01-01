// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  testWidgets('flow ink follows the clock while leaving its child mounted', (
    t,
  ) async {
    final clock = ValueNotifier(0.0);
    addTearDown(clock.dispose);
    var builds = 0;
    Widget page({required bool dark, bool still = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: still),
        child: Center(
          child: NexioFlowInk(
            viewport: const Size(320, 680),
            topCenter: const Offset(160, 200),
            background: NexioFlowBackground.os3(
              seconds: clock,
              dark: dark,
              tablet: false,
            ),
            dark: dark,
            child: Builder(
              builder: (context) {
                builds++;
                return const SizedBox(
                  width: 216,
                  child: FittedBox(child: Text('Title')),
                );
              },
            ),
          ),
        ),
      ),
    );
    for (final dark in [false, true]) {
      await t.pumpWidget(page(dark: dark));
      await t.pumpAndSettle();
      expect(find.text('Title'), findsOneWidget);
      expect(find.byType(ShaderMask), findsOneWidget);
      final count = builds;
      clock.value += 1;
      expect(t.binding.hasScheduledFrame, isTrue);
      await t.pump();
      expect(builds, count);
      expect(t.takeException(), isNull);
      await t.pumpWidget(page(dark: dark, still: true));
      await t.pumpAndSettle();
      clock.value += 1;
      expect(t.binding.hasScheduledFrame, isFalse);
    }
    await t.pumpWidget(page(dark: true));
    await t.pumpAndSettle();
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpAndSettle();
    clock.value += 1;
    expect(t.binding.hasScheduledFrame, isFalse);
  });

  testWidgets(
    'OS3 selects independent phone and tablet palettes with the same phase',
    (t) async {
      final clock = ValueNotifier(0.0);
      addTearDown(clock.dispose);
      final colors = <Color>{};
      for (final dark in [false, true]) {
        for (final tablet in [false, true]) {
          final flow = NexioFlowBackground.os3(
            seconds: clock,
            dark: dark,
            tablet: tablet,
          );
          colors.add(flow.colors.first);
          expect(flow.colors, hasLength(12));
          expect(
            flow.motion.period,
            tablet
                ? 7
                : dark
                ? 8
                : 5,
          );
          await t.pumpWidget(MaterialApp(home: flow));
          for (final seconds in [2.7, 6.1, 10.2, 14.7, 19.2]) {
            clock.value = seconds;
            await t.pump();
            expect(t.takeException(), isNull);
          }
        }
      }
      expect(colors, hasLength(4));
    },
  );
  testWidgets(
    'flow shares a clock without rebuilding the page and detaches when inactive',
    (tester) async {
      final seconds = ValueNotifier(0.0);
      addTearDown(seconds.dispose);
      int builds = 0;
      Future<void> show({bool active = true, bool reduce = false}) async {
        await tester.pumpWidget(
          MaterialApp(
            home: TickerMode(
              enabled: active,
              child: MediaQuery(
                data: MediaQueryData(disableAnimations: reduce),
                child: Builder(
                  builder: (c) {
                    builds++;
                    return Center(
                      child: SizedBox(
                        width: 360,
                        height: 560,
                        child: NexioFlowBackground(
                          colors: const [
                            Colors.red,
                            Colors.amber,
                            Colors.cyan,
                            Colors.green,
                            Colors.blue,
                            Colors.orange,
                          ],
                          seconds: seconds,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await show();
      final initial = builds;
      expect(
        tester.getSize(find.byType(NexioFlowBackground)),
        const Size(360, 560),
      );
      for (final t in [1.0, 9.2, 13.5, 31.2]) {
        seconds.value = t;
        expect(tester.binding.hasScheduledFrame, isTrue);
        await tester.pump();
        expect(builds, initial);
      }
      await show(active: false);
      seconds.value = 35;
      expect(tester.binding.hasScheduledFrame, isFalse);
      await show(reduce: true);
      seconds.value = 38;
      expect(tester.binding.hasScheduledFrame, isFalse);
      await show();
      seconds.value = 40;
      expect(tester.binding.hasScheduledFrame, isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      seconds.value = 42;
      expect(tester.binding.hasScheduledFrame, isFalse);
    },
  );
}
