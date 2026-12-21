// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  testWidgets('a trailing check has no duplicate label or tap recognizer', (
    t,
  ) async {
    int taps = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NexioTile(
            'Evening',
            trailing: const NexioCheckMark(value: true),
            onTap: () => taps++,
          ),
        ),
      ),
    );
    expect(find.text('Evening'), findsOneWidget);
    expect(t.getSize(find.byType(NexioCheckMark)), const Size.square(26));
    await t.tap(find.byType(NexioCheckMark));
    await t.pumpAndSettle();
    expect(taps, 1);
  });

  final control = find.byType(NexioCheckbox);
  void check(WidgetTester t, bool? value) {
    final node = t.widget<Semantics>(
      find.descendant(of: control, matching: find.byType(Semantics)).first,
    );
    expect(node.properties.mixed, value == null);
    expect(node.properties.checked, value == true);
    expect(
      t.getSize(
        find.descendant(of: control, matching: find.byType(CustomPaint)),
      ),
      const Size.square(26),
    );
  }

  Future<void> show(
    WidgetTester t,
    bool? value, {
    bool reduce = false,
    VoidCallback? tap,
  }) async {
    await t.pumpWidget(
      MaterialApp(
        theme: nexioTheme(),
        home: Scaffold(
          body: Center(
            child: MediaQuery(
              data: MediaQueryData(disableAnimations: reduce),
              child: NexioCheckbox(
                value: value,
                label: '单周',
                onTap: tap,
                haptics: false,
              ),
            ),
          ),
        ),
      ),
    );
  }

  CustomPainter painter(WidgetTester t) => t
      .widget<CustomPaint>(
        find.descendant(of: control, matching: find.byType(CustomPaint)),
      )
      .painter!;

  testWidgets(
    'partial checkbox has a distinct state, smooth stroke and handles interruptions',
    (t) async {
      await show(t, false);
      check(t, false);
      final empty = painter(t);
      await show(t, null);
      check(t, null);
      await t.pump(const Duration(milliseconds: 85));
      final mid = painter(t);
      expect(mid.shouldRepaint(empty), isTrue);
      await show(t, true);
      await t.pump(const Duration(milliseconds: 80));
      expect(painter(t).shouldRepaint(mid), isTrue);
      await t.pumpAndSettle();
      check(t, true);
      final selected = painter(t);
      await show(t, false);
      await t.pumpAndSettle();
      expect(painter(t).shouldRepaint(selected), isTrue);
      expect(painter(t).shouldRepaint(empty), isFalse);
    },
  );

  testWidgets(
    'disabled and reduce motion keep independent tap and animation states',
    (t) async {
      var count = 0;
      await show(t, null, reduce: true);
      final before = painter(t);
      await t.tap(find.text('单周'), warnIfMissed: false);
      expect(count, 0);
      await show(t, true, reduce: true, tap: () => count++);
      await t.pump();
      check(t, true);
      final after = painter(t);
      expect(after.shouldRepaint(before), isTrue);
      await t.pump(const Duration(milliseconds: 100));
      expect(painter(t).shouldRepaint(after), isFalse);
      await t.tap(find.text('单周'));
      await t.pumpAndSettle();
      expect(count, 1);
    },
  );
}
