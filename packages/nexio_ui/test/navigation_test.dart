// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  testWidgets('expanded rail rows keep vertical selection, taps and drags', (
    t,
  ) async {
    int current = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (_, set) => NexioBar(
              direction: Axis.vertical,
              indicatorKey: const Key('rail-highlight'),
              itemExtent: 52,
              thickness: 234,
              items: const [
                NexioBarItem(NexioSymbol.album, 'A'),
                NexioBarItem(NexioSymbol.months, 'B'),
              ],
              index: current,
              onSelected: (i) => set(() => current = i),
              itemBuilder: (_, item, selected) =>
                  Center(child: Text('${item.label} $selected')),
            ),
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('A'), findsOneWidget);
    expect(find.bySemanticsLabel('B'), findsOneWidget);
    final highlight = find.byKey(const Key('rail-highlight'));
    expect(t.getSize(highlight), const Size(226, 48));
    expect(t.getCenter(highlight), t.getCenter(find.text('A true')));
    await t.tap(find.text('B false'));
    await t.pumpAndSettle();
    expect(find.text('B true'), findsOneWidget);
    await t.drag(find.text('B true'), const Offset(0, -52));
    await t.pumpAndSettle();
    expect(find.text('A true'), findsOneWidget);
  });

  const items = [
    NexioBarItem(NexioSymbol.album, 'Today'),
    NexioBarItem(NexioSymbol.months, 'Week'),
    NexioBarItem(NexioSymbol.settings, 'Settings'),
  ];
  final indicator = find.byKey(const Key('indicator'));

  testWidgets('the phone bar balances its icons above a 16 dp label line', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: Center(
          child: NexioBar(
            items: const [
              NexioBarItem(NexioSymbol.album, '今日'),
              NexioBarItem(NexioSymbol.months, '课程表'),
            ],
            index: 0,
            onSelected: (_) {},
          ),
        ),
      ),
    );
    final center = t.getCenter(find.byType(NexioBar)).dy;
    for (final (i, label) in ['今日', '课程表'].indexed) {
      final icon = t.getRect(find.byType(NexioIcon).at(i));
      final text = t.getRect(find.text(label));
      expect(center - icon.center.dy, closeTo(9, .25));
      expect(text.top - icon.bottom, closeTo(2, .1));
      expect(text.center.dx, closeTo(icon.center.dx, .1));
    }
  });

  for (final axis in Axis.values) {
    testWidgets(
      '$axis preview contracts on hold and hands back to the page after release',
      (t) async {
        final position = AnimationController(vsync: t);
        addTearDown(position.dispose);
        final calls = <int>[];
        var tab = 0;
        await t.pumpWidget(
          MaterialApp(
            home: Center(
              child: StatefulBuilder(
                builder: (_, update) => NexioBar(
                  items: items.take(2).toList(),
                  direction: axis,
                  position: position,
                  index: tab,
                  indicatorKey: const Key('indicator'),
                  onSelected: (i) => update(() {
                    tab = i;
                    calls.add(i);
                  }),
                ),
              ),
            ),
          ),
        );
        final initial = t.getRect(indicator);
        final week = t.getCenter(find.text('Week'));
        final shift = axis == Axis.horizontal
            ? const Offset(72, 0)
            : const Offset(0, 76);
        final selected = initial.shift(shift);
        if (axis == Axis.horizontal) {
          expect(initial.size, const Size(71, 48));
          expect(initial.center.dx, t.getCenter(find.text('Today')).dx);
          expect(selected.center.dx, week.dx);
        }

        final hold = await t.startGesture(week);
        await t.pump();
        await t.pump(const Duration(milliseconds: 75));
        expect(
          (t.getCenter(indicator) - initial.center).distance,
          inExclusiveRange(2, shift.distance),
        );
        await t.pumpAndSettle();
        expect(t.getRect(indicator), selected.deflate(2));
        expect(position.value, 0);
        expect(calls, isEmpty);
        await hold.cancel();
        await t.pumpAndSettle();
        expect(t.getRect(indicator), initial);
        expect(calls, isEmpty);

        final retry = await t.startGesture(week);
        await t.pumpAndSettle();
        await retry.up();
        await t.pumpAndSettle();
        expect(calls, [1]);
        expect(t.getRect(indicator), selected);
        // A late frame of the page transition must not replay the preview.
        position.value = .3;
        await t.pump();
        expect(t.getRect(indicator), selected);
        position.value = 1;
        await t.pump();
        position.value = .5;
        await t.pump();
        expect(t.getRect(indicator), initial.shift(shift * .5));
      },
    );
  }

  testWidgets(
    'a contact cancelled by a different pointer cannot end a preview',
    (t) async {
      var calls = 0;
      await t.pumpWidget(
        MaterialApp(
          home: Center(
            child: NexioBar(
              items: items,
              index: 0,
              indicatorKey: const Key('indicator'),
              onSelected: (_) => calls++,
            ),
          ),
        ),
      );
      final start = t.getRect(indicator);
      final point = t.getCenter(find.text('Week'));
      final finger = await t.startGesture(point);
      await t.pumpAndSettle();
      final preview = t.getRect(indicator);
      expect(preview.center.dx, greaterThan(start.center.dx));
      final second = await t.startGesture(point);
      await second.cancel();
      await t.pumpAndSettle();
      expect(t.getRect(indicator), preview);
      await finger.cancel();
      await t.pumpAndSettle();
      expect(calls, 0);
      expect(t.getRect(indicator), start);
    },
  );

  for (final axis in Axis.values) {
    testWidgets('$axis tap, drag, release and cancel', (tester) async {
      int tab = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: StatefulBuilder(
              builder: (c, setState) => NexioBar(
                indicatorKey: const Key('indicator'),
                direction: axis,
                items: items,
                index: tab,
                onSelected: (i) => setState(() => tab = i),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Week'));
      await tester.pumpAndSettle();
      expect(tab, 1);
      final center = tester.getCenter(indicator);
      final move = axis == Axis.horizontal
          ? const Offset(80, 0)
          : const Offset(0, 80);
      final drag = await tester.startGesture(center);
      await drag.moveBy(move * .35);
      await drag.moveBy(move * .65);
      await tester.pump();
      expect((tester.getCenter(indicator) - center).distance, greaterThan(40));
      expect(tab, 1);
      await drag.cancel();
      await tester.pumpAndSettle();
      expect(tab, 1);
      expect(tester.getCenter(indicator), center);
      await tester.dragFrom(center, move);
      await tester.pumpAndSettle();
      expect(tab, 2);
      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();
      expect(tab, 0);
    });
  }

  testWidgets('tracks the page clock without moving the buttons', (
    tester,
  ) async {
    final position = AnimationController(vsync: tester);
    addTearDown(position.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: NexioBar(
            indicatorKey: const Key('indicator'),
            items: items.take(2).toList(),
            index: 0,
            onSelected: (_) {},
            position: position,
          ),
        ),
      ),
    );
    final target = tester.getCenter(find.text('Week'));
    final indicatorLeft = tester.getCenter(indicator).dx;
    position.value = .5;
    await tester.pump();
    expect(tester.getCenter(indicator).dx, 400);
    position.value = 1;
    await tester.pump();
    expect(tester.getCenter(indicator).dx, 800 - indicatorLeft);
    expect(tester.getCenter(find.text('Week')), target);
  });

  testWidgets('search prefix does not claim the entire input width', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(width: 300, child: NexioSearch(hint: 'Search')),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'Time');
    expect(find.text('Time'), findsOneWidget);
    expect(tester.getSize(find.byType(EditableText)).width, greaterThan(200));
  });
}
