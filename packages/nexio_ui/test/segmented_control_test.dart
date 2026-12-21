// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  final indicator = find.byKey(const Key('pill'));
  final control = find.byType(NexioSegmentedControl);
  late int selected;
  late List<int> calls;

  Future<void> show(
    WidgetTester t, {
    bool rtl = false,
    bool accept = true,
    bool reduce = false,
  }) async {
    selected = 0;
    calls = [];
    await t.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduce),
          child: Directionality(
            textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
            child: Material(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    SizedBox(
                      width: 368,
                      child: StatefulBuilder(
                        builder: (_, update) => NexioSegmentedControl(
                          indicatorKey: const Key('pill'),
                          options: const ['Lesson', 'Agenda', 'Exam'],
                          index: selected,
                          onSelected: (i) {
                            calls.add(i);
                            if (accept) update(() => selected = i);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 1500),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'contact moves the capsule before release and cancel rolls back',
    (t) async {
      await show(t);
      final start = t.getCenter(indicator);
      final contact = await t.startGesture(t.getCenter(find.text('Agenda')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 58));
      expect(
        t.getCenter(indicator).dx,
        inExclusiveRange(start.dx, start.dx + 120),
      );
      expect(t.getRect(indicator).width, greaterThan(120));
      expect(calls, isEmpty);
      await contact.cancel();
      await t.pumpAndSettle();
      expect(calls, isEmpty);
      expect(t.getCenter(indicator), start);
    },
  );

  testWidgets(
    'drag with vertical scroll parent does not accept the earlier press',
    (t) async {
      await show(t);
      final start = t.getCenter(indicator);
      await t.drag(find.text('Agenda'), const Offset(0, -74));
      await t.pumpAndSettle();
      expect(calls, isEmpty);
      expect(t.getTopLeft(control).dy, lessThan(0));
      expect(t.getCenter(indicator).dx, start.dx);
    },
  );

  for (final rtl in [false, true]) {
    testWidgets(
      'short flick advances one slot, long drag keeps the far slot rtl=$rtl',
      (t) async {
        await show(t, rtl: rtl);
        final direction = rtl ? -1.0 : 1.0;
        await t.timedDragFrom(
          t.getCenter(indicator),
          Offset(43 * direction, 0),
          const Duration(milliseconds: 40),
          frequency: 120,
        );
        await t.pumpAndSettle();
        expect(calls, [1]);
        expect(
          t.getCenter(indicator).dx,
          closeTo(t.getCenter(find.text('Agenda')).dx, .1),
        );
        await t.tap(find.text('Lesson'));
        await t.pumpAndSettle();
        await t.dragFrom(t.getCenter(indicator), Offset(227 * direction, 0));
        await t.pumpAndSettle();
        expect(calls, [1, 0, 2]);
        expect(
          t.getCenter(indicator).dx,
          closeTo(t.getCenter(find.text('Exam')).dx, .1),
        );
      },
    );
  }

  testWidgets('quick reversal settles on the latest accepted option', (
    t,
  ) async {
    await show(t);
    final left = t.getCenter(indicator);
    await t.tap(find.text('Exam'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 70));
    final middle = t.getCenter(indicator);
    await t.tap(find.text('Lesson'));
    await t.pump();
    expect(t.getCenter(indicator), middle);
    await t.pumpAndSettle();
    expect(calls, [2, 0]);
    expect(t.getCenter(indicator), left);
  });

  testWidgets('parent can reject a tap or drag', (t) async {
    await show(t, accept: false);
    final start = t.getCenter(indicator);
    await t.tap(find.text('Agenda'));
    await t.pumpAndSettle();
    expect(t.getCenter(indicator), start);
    await t.dragFrom(start, const Offset(135, 0));
    await t.pumpAndSettle();
    expect(calls, [1, 1]);
    expect(t.getCenter(indicator), start);
  });

  testWidgets('reduced motion commits with no settling animation', (t) async {
    await show(t, reduce: true);
    await t.tap(find.text('Exam'));
    await t.pump();
    expect(
      t.getCenter(indicator).dx,
      closeTo(t.getCenter(find.text('Exam')).dx, .1),
    );
    expect(t.binding.transientCallbackCount, 0);
  });

  testWidgets(
    'bar releases its drag override back to the external page clock',
    (t) async {
      final position = AnimationController(vsync: t);
      addTearDown(position.dispose);
      var index = 0;
      await t.pumpWidget(
        MaterialApp(
          home: Center(
            child: StatefulBuilder(
              builder: (_, update) => NexioBar(
                items: const [
                  NexioBarItem(NexioSymbol.album, 'A'),
                  NexioBarItem(NexioSymbol.months, 'B'),
                ],
                index: index,
                position: position.view,
                indicatorKey: const Key('pill'),
                onSelected: (i) => update(() {
                  index = i;
                  position.value = i.toDouble();
                }),
              ),
            ),
          ),
        ),
      );
      final start = t.getCenter(indicator);
      await t.dragFrom(start, const Offset(65, 0));
      await t.pumpAndSettle();
      expect(index, 1);
      final finish = t.getCenter(indicator);
      position.value = .63;
      await t.pump();
      expect(
        t.getCenter(indicator).dx,
        closeTo(start.dx + (finish.dx - start.dx) * .63, .001),
      );
    },
  );
}
