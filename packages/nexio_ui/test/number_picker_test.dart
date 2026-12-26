import 'dart:ui' show SemanticsAction;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  Future<void> show(
    WidgetTester t,
    NexioPickerController controller, {
    ValueChanged<int>? onChanged,
    bool enabled = true,
  }) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 80,
              child: NexioNumberPicker(
                controller: controller,
                label: 'Hour',
                haptics: false,
                enabled: enabled,
                onChanged: onChanged,
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    addTearDown(controller.dispose);
  }

  testWidgets(
    'disabled wheels retain the value and reject drag, keys and semantics actions',
    (t) async {
      final c = NexioPickerController(max: 30, initial: 10, wrap: true);
      final changes = <int>[];
      await show(t, c, onChanged: changes.add, enabled: false);
      final semantics = t
          .getSemantics(find.bySemanticsLabel('Hour'))
          .getSemanticsData();
      expect(semantics.hasAction(SemanticsAction.increase), isFalse);
      expect(semantics.hasAction(SemanticsAction.decrease), isFalse);
      await t.drag(find.byType(ListWheelScrollView), const Offset(0, -105));
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await t.pumpAndSettle();
      expect(c.value, 10);
      expect(changes, isEmpty);
    },
  );
  testWidgets('wraps over both ends and jumps to a requested value', (t) async {
    final c = NexioPickerController(min: 5, max: 16, wrap: true);
    expect(c.value, 5);
    final values = <int>[];
    await show(t, c, onChanged: values.add);
    await t.drag(find.byType(ListWheelScrollView), const Offset(0, 69));
    await t.pumpAndSettle();
    expect(c.value, 16);
    expect(values.last, 16);
    await t.drag(find.byType(ListWheelScrollView), const Offset(0, -69));
    await t.pumpAndSettle();
    expect(c.value, 5);
    c.jumpToValue(9);
    await t.pumpAndSettle();
    expect(c.value, 9);
    expect(values.last, 9);
  });
  testWidgets('confirmation rounds the actual dragged and coasting position', (
    t,
  ) async {
    final c = NexioPickerController(min: 1, max: 60, initial: 10);
    await show(t, c);
    final list = find.byType(ListWheelScrollView);
    final touch = await t.startGesture(t.getCenter(list));
    await touch.moveBy(const Offset(0, -26));
    await t.pump();
    await touch.moveBy(const Offset(0, -37));
    await t.pump();
    expect(c.value, 11);
    await touch.up();
    await t.pumpAndSettle();
    await t.fling(list, const Offset(0, -100), 1100);
    await t.pump(const Duration(milliseconds: 35));
    expect(c.position.isScrollingNotifier.value, isTrue);
    expect(c.value, (c.offset / 60).round() + 1);
    await t.pumpAndSettle();
    expect(c.value, inInclusiveRange(12, 60));
  });
  testWidgets('arrow keys and accessibility actions respect finite limits', (
    t,
  ) async {
    final c = NexioPickerController(min: 1, max: 2, initial: 0);
    await show(t, c);
    expect(c.value, 1);
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await t.pumpAndSettle();
    expect(c.value, 2);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await t.pumpAndSettle();
    expect(c.value, 2);
    expect(find.bySemanticsLabel('Hour'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await t.pumpAndSettle();
    expect(c.value, 1);
  });
}
