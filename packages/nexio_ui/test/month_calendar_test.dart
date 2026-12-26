// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  late DateTime first;
  DateTime? second;
  Future<void> show(
    WidgetTester t,
    NexioDateMode mode, {
    bool reduce = false,
  }) async {
    first = DateTime(2028, 2, 27);
    second = mode == NexioDateMode.range ? first : null;
    await t.pumpWidget(
      MaterialApp(
        theme: nexioTheme(),
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(
              disableAnimations: reduce,
              textScaler: const TextScaler.linear(1.5),
            ),
            child: SizedBox(
              width: 284,
              child: StatefulBuilder(
                builder: (context, update) => NexioMonthCalendar(
                  mode: mode,
                  firstYear: 2028,
                  lastYear: 2028,
                  monthLabel: (d) => 'Month ${d.month}',
                  dateLabel: (d) => 'day ${d.day}',
                  first: first,
                  second: second,
                  onChanged: (a, b) => update(() {
                    first = a;
                    second = b;
                  }),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Finder nav(bool next) => find.byWidgetPredicate(
    (v) =>
        v is NexioIcon &&
        v.symbol ==
            (next ? NexioSymbol.chevronForward : NexioSymbol.chevronBackward),
  );

  testWidgets('leap day, reverse cross-month range and slide direction', (
    t,
  ) async {
    await show(t, NexioDateMode.range);
    expect(find.text('29'), findsOneWidget);
    await t.tap(nav(true));
    await t.pump();
    await t.pump(const Duration(milliseconds: 85));
    final days = find.text('28');
    expect(days, findsNWidgets(2));
    expect(t.getCenter(days.last).dx, greaterThan(t.getCenter(days.first).dx));
    await t.pumpAndSettle();
    await t.tap(find.text('3'));
    await t.pumpAndSettle();
    expect(first, DateTime(2028, 3, 3));
    expect(second, isNull);
    await t.tap(nav(false));
    await t.pump();
    await t.pump(const Duration(milliseconds: 85));
    expect(t.getCenter(days.last).dx, lessThan(t.getCenter(days.first).dx));
    await t.pumpAndSettle();
    await t.tap(find.text('29'));
    await t.pumpAndSettle();
    expect(first, DateTime(2028, 2, 29));
    expect(second, DateTime(2028, 3, 3));
  });

  testWidgets(
    'dual calendar keeps role order, moves to an unassigned second date and permits editing either',
    (t) async {
      await show(t, NexioDateMode.dual);
      await t.tap(find.text('24'));
      await t.pumpAndSettle();
      await t.tap(find.text('16'));
      await t.pumpAndSettle();
      expect(first, DateTime(2028, 2, 24));
      expect(second, DateTime(2028, 2, 16));
      await t.tap(find.text('day 24'));
      await t.pumpAndSettle();
      await t.tap(find.text('11'));
      await t.pumpAndSettle();
      expect(first, DateTime(2028, 2, 11));
      expect(second, DateTime(2028, 2, 16));
    },
  );

  testWidgets('year limit and reduced motion with single-day selection', (
    t,
  ) async {
    await show(t, NexioDateMode.single, reduce: true);
    await t.tap(nav(false));
    await t.pump();
    expect(find.text('Month 1'), findsOneWidget);
    expect(find.text('28'), findsOneWidget);
    await t.tap(nav(false));
    await t.pumpAndSettle();
    expect(find.text('Month 1'), findsOneWidget);
    await t.tap(find.text('1'));
    await t.pumpAndSettle();
    expect(first, DateTime(2028, 1));
    expect(second, first);
  });

  testWidgets(
    'a pinned range end responds to a tap or hold and drag and skips disabled endpoints',
    (t) async {
      Set<int> range = {6, 7};
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, update) => NexioRangeGrid(
                count: 7,
                columns: 7,
                selection: range,
                label: (day) => '$day',
                fixedAnchor: 7,
                enabled: (day) => day > 1,
                onChanged: (value) => update(() => range = value),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('5'));
      await t.pumpAndSettle();
      expect(range, {5, 6, 7});
      await t.tap(find.text('1'));
      expect(range, {5, 6, 7});
      final drag = await t.startGesture(t.getCenter(find.text('4')));
      await t.pump(const Duration(milliseconds: 580));
      expect(range, {4, 5, 6, 7});
      await drag.moveTo(t.getCenter(find.text('6')));
      await t.pump();
      expect(range, {6, 7});
      await drag.moveTo(t.getCenter(find.text('1')));
      await drag.up();
      await t.pumpAndSettle();
      expect(range, {6, 7});
    },
  );
  testWidgets(
    'a headerless calendar follows the supplied month and leap year',
    (t) async {
      DateTime? picked;
      Future<void> calendar(int year) async {
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: NexioMonthCalendar(
                first: DateTime(year, 2, 17),
                padding: EdgeInsets.zero,
                showHeader: false,
                monthLabel: (month) => 'Header',
                onChanged: (a, b) => picked = a,
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
      }

      await calendar(2027);
      expect(find.text('Header'), findsNothing);
      expect(find.text('29'), findsNothing);
      await calendar(2028);
      await t.tap(find.text('29'));
      await t.pumpAndSettle();
      expect(picked, DateTime(2028, 2, 29));
    },
  );
}
