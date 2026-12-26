// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  testWidgets('input, blur and an external slider share the committed value', (
    t,
  ) async {
    int value = 12;
    late StateSetter set;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (_, update) {
              set = update;
              return NexioInlineNumber(
                value: value,
                min: -50,
                max: 50,
                label: 'Brightness',
                showPlus: true,
                onChanged: (v) => update(() => value = v),
              );
            },
          ),
        ),
      ),
    );
    final field = find.byType(TextField);
    expect(find.text('+12'), findsOneWidget);
    await t.enterText(field, '-');
    await t.pump();
    expect(value, 12);
    expect(find.text('-'), findsOneWidget);
    await t.enterText(field, '-23,6');
    await t.pump();
    expect(value, -24);
    expect(find.text('-23,6'), findsOneWidget);
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    expect(find.text('-24'), findsOneWidget);
    set(() => value = 42);
    await t.pump();
    expect(find.text('+42'), findsOneWidget);
    await t.enterText(field, '234');
    await t.pump();
    expect(value, 50);
    await t.enterText(field, 'NaN');
    await t.pump();
    await t.tapAt(const Offset(200, 100));
    await t.pumpAndSettle();
    expect(find.text('+50'), findsOneWidget);
  });
}
