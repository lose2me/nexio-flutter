// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  Future<void> show(
    WidgetTester t,
    Widget child, {
    bool reduce = false,
    double scale = 1,
  }) async {
    await t.pumpWidget(
      MaterialApp(
        theme: nexioTheme(),
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(
              disableAnimations: reduce,
              textScaler: TextScaler.linear(scale),
            ),
            child: Center(child: SizedBox(width: 270, child: child)),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets(
    'initial text starts with the caret at the leading edge on focus',
    (t) async {
      await show(
        t,
        const NexioTextField(
          label: 'Term',
          initialValue: 'Fall',
          autofocus: true,
        ),
      );
      final edit = t.widget<EditableText>(find.byType(EditableText));
      expect(edit.focusNode.hasFocus, isTrue);
      expect(
        edit.controller.selection,
        const TextSelection.collapsed(offset: 0),
      );
    },
  );

  testWidgets(
    'focus leaves the placeholder centered and typing moves it inside the same box',
    (t) async {
      var value = '';
      await show(
        t,
        NexioTextField(
          label: 'Name',
          inDialog: true,
          onChanged: (input) => value = input,
        ),
      );
      final field = find.byType(TextField);
      final label = find.text('Name');
      final original = t.getRect(field);
      final y = t.getCenter(label).dy;
      expect(y, closeTo(original.center.dy, 2));
      await t.tapAt(t.getCenter(label));
      await t.pumpAndSettle();
      expect(t.getCenter(label).dy, y);
      await t.enterText(field, 'Math');
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      final moving = t.getCenter(label).dy;
      await t.pumpAndSettle();
      expect(value, 'Math');
      expect(moving, lessThan(y));
      expect(t.getCenter(label).dy, lessThan(moving));
      expect(t.getRect(field), original);
      expect(t.getTopLeft(label).dy, greaterThan(original.top));
      expect(
        t.getBottomLeft(label).dy,
        lessThanOrEqualTo(t.getTopLeft(find.byType(EditableText)).dy + 2),
      );
      await t.enterText(field, '');
      await t.pumpAndSettle();
      expect(t.getCenter(label).dy, y);
    },
  );

  testWidgets(
    'replacing and clearing controllers updates the label without disposing callers',
    (t) async {
      final first = TextEditingController(text: 'Design');
      final second = TextEditingController();
      addTearDown(first.dispose);
      addTearDown(second.dispose);
      Widget field(TextEditingController? c) =>
          NexioTextField(label: 'Course', controller: c);
      await show(t, field(first), reduce: true);
      double size() => t.widget<Text>(find.text('Course')).style!.fontSize!;
      expect(size(), 10);
      await show(t, field(second), reduce: true);
      expect(size(), 17);
      first.clear();
      second.text = 'Music';
      await t.pump();
      expect(size(), 10);
      await show(t, field(null), reduce: true);
      expect(find.text('Music'), findsOneWidget);
      second.clear();
      await t.pump();
      expect(size(), 10);
      await show(t, field(first));
      expect(size(), 17);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'multiline input can be validated, corrected and submitted at large text sizes',
    (t) async {
      final form = GlobalKey<FormState>();
      await show(
        t,
        Form(
          key: form,
          child: NexioTextField(
            label: 'Long course name',
            maxLines: 3,
            validator: (v) => v!.isEmpty ? 'Required' : null,
          ),
        ),
        scale: 2.0,
      );
      expect(form.currentState!.validate(), isFalse);
      await t.pumpAndSettle();
      expect(find.text('Required'), findsOneWidget);
      await t.enterText(find.byType(TextField), 'Fall\nTerm');
      expect(form.currentState!.validate(), isTrue);
      await t.pumpAndSettle();
      expect(find.text('Fall\nTerm'), findsOneWidget);
      expect(find.text('Required'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
}
