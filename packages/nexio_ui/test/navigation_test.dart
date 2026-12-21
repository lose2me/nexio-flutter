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
