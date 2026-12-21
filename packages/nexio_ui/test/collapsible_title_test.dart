// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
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
