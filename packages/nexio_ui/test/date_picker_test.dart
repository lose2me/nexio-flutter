// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  Future<NexioDateController> open(
    WidgetTester t,
    DateTime date, {
    bool annual = false,
    double scale = 1,
  }) async {
    final controller = NexioDateController(date);
    addTearDown(controller.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: SizedBox(
                width: 245,
                child: NexioDatePicker(
                  controller: controller,
                  showYear: !annual,
                  format: (f, i) => '$i${['年', '月', '日'][f.index]}',
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    return controller;
  }

  testWidgets('shorter months and leap days are valid before a frame commits', (
    t,
  ) async {
    final c = await open(t, DateTime(2024, 1, 31));
    expect(c.value, DateTime(2024, 1, 31));
    c.month.jumpToValue(2);
    expect(c.value, DateTime(2024, 2, 29));
    await t.pumpAndSettle();
    expect(c.day.max, 29);
    c.year.jumpToValue(2025);
    await t.pumpAndSettle();
    expect(c.value, DateTime(2025, 2, 28));
    c.month.jumpToValue(4);
    await t.pumpAndSettle();
    expect(c.day.max, 30);
    expect(c.day.value, 28);
    expect(t.takeException(), isNull);
  });
  testWidgets('annual dates use the pinned year and support wrapping', (
    t,
  ) async {
    final c = await open(t, DateTime(2000, 2, 29), annual: true);
    expect(find.byType(NexioNumberPicker), findsNWidgets(2));
    c.day.jumpToItem(c.day.index + 1);
    expect(c.value, DateTime(2000, 2, 1));
    c.day.jumpToItem(c.day.index - 1);
    expect(c.value, DateTime(2000, 2, 29));
    await t.pumpAndSettle();
  });
  testWidgets('coasting year, month and day never overflow in a compact row', (
    t,
  ) async {
    final c = await open(t, DateTime(2028, 2, 29), scale: 2.5);
    for (int i = 0; i < 3; i++) {
      await t.fling(
        find.byType(NexioNumberPicker).at(i),
        const Offset(0, -120),
        900,
      );
      for (int j = 0; j < 12; j++) {
        await t.pump(const Duration(milliseconds: 34));
        expect(c.value.month, c.month.value);
        expect(c.value.year, c.year.value);
      }
    }
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
  testWidgets('optional wraparound years still clamp a leap day', (t) async {
    final date = NexioDateController(
      DateTime(2028, 2, 29),
      firstYear: 2027,
      lastYear: 2028,
      wrapYear: true,
    );
    addTearDown(date.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: NexioDatePicker(controller: date)),
      ),
    );
    await t.pumpAndSettle();
    date.year.jumpToItem(2);
    await t.pumpAndSettle();
    expect(date.value, DateTime(2027, 2, 28));
  });
}
