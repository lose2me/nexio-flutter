// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart' show DeviceGestureSettings;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miuix_flutter/miuix_flutter.dart';

void main() {
  final control = find.byType(MiuixSwitch);
  final drawing = find.descendant(
    of: control,
    matching: find.byType(CustomPaint),
  );

  List<(RRect, int)> shapes(WidgetTester t) {
    final canvas = TestRecordingCanvas();
    t.widget<CustomPaint>(drawing).painter!.paint(canvas, t.getSize(drawing));
    return [
      for (final call in canvas.invocations.map((item) => item.invocation))
        if (call.memberName == #drawRRect)
          (
            call.positionalArguments.first as RRect,
            (call.positionalArguments.last as Paint).color.toARGB32(),
          ),
    ];
  }

  Rect thumb(WidgetTester t) => shapes(t).last.$1.outerRect;

  Future<void> show(
    WidgetTester t,
    List<bool> changes, {
    bool enabled = true,
    bool rtl = false,
    bool reduce = false,
    bool dark = false,
    bool accept = true,
  }) async {
    await t.pumpWidget(
      MaterialApp(
        theme: dark ? ThemeData.dark() : ThemeData.light(),
        themeAnimationDuration: Duration.zero,
        home: Scaffold(
          body: Center(
            child: Directionality(
              textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
              child: MediaQuery(
                data: MediaQueryData(
                  devicePixelRatio: 2,
                  disableAnimations: reduce,
                  gestureSettings: const DeviceGestureSettings(touchSlop: 6),
                ),
                child: StatefulBuilder(
                  builder: (context, redraw) => MiuixSwitch(
                    label: 'option',
                    haptics: false,
                    value: accept && (changes.lastOrNull ?? false),
                    onChanged: enabled
                        ? (v) => redraw(() => changes.add(v))
                        : null,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.pump();
  }

  testWidgets('tap stretches and a second tap redirects the current spring', (
    t,
  ) async {
    final changes = <bool>[];
    await show(t, changes);
    expect(t.getSize(control), const Size.square(48));
    expect(shapes(t).first.$1.outerRect, const Rect.fromLTWH(0, 11, 48, 26));
    expect(shapes(t).first.$2, 0xffe5e5e5);
    final rest = thumb(t);
    expect(rest, const Rect.fromLTWH(3, 14, 20, 20));
    await t.tap(control);
    await t.pump();
    await t.pump(const Duration(milliseconds: 70));
    final middle = thumb(t);
    expect(middle.width, inInclusiveRange(25, 26));
    expect(middle.left, inExclusiveRange(3, 25));
    await t.tap(control);
    await t.pump();
    expect(thumb(t).left, closeTo(middle.left, .01));
    await t.pumpAndSettle();
    expect(thumb(t), rest);
    expect(changes, [true, false]);
  });

  for (final rtl in [false, true]) {
    testWidgets(
      'first drag delta is kept and the thumb tracks the finger in RTL=$rtl',
      (t) async {
        final changes = <bool>[];
        await show(t, changes, rtl: rtl);
        final start = thumb(t);
        final gesture = await t.startGesture(t.getCenter(control));
        final delta = rtl ? -14.0 : 14.0;
        await gesture.moveBy(Offset(delta, 0));
        await t.pump();
        expect(thumb(t), start.shift(Offset(delta, 0)));
        expect(changes, isEmpty);
        await t.pump(const Duration(milliseconds: 120));
        await gesture.up();
        await t.pumpAndSettle();
        expect(changes, [true]);
        expect(thumb(t).left, rtl ? 3 : 25);
      },
    );
  }

  testWidgets(
    'cancellation, disabling and declined edits return to the owner',
    (t) async {
      final changes = <bool>[];
      await show(t, changes, accept: false);
      Future<TestGesture> move() async {
        final gesture = await t.startGesture(t.getCenter(control));
        await gesture.moveBy(const Offset(16, 0));
        await t.pump();
        expect(thumb(t).left, 19);
        return gesture;
      }

      await (await move()).cancel();
      await t.pumpAndSettle();
      expect(changes, isEmpty);
      expect(thumb(t).left, 3);
      await (await move()).up();
      await t.pumpAndSettle();
      expect(changes, [true]);
      expect(thumb(t).left, 3);
      changes.clear();
      final drag = await move();
      await show(t, changes, enabled: false);
      await drag.up();
      await t.pumpAndSettle();
      expect(changes, isEmpty);
      expect(thumb(t).left, 3);
      expect(shapes(t).map((e) => e.$2), [0x80e5e5e5, 0x8affffff]);
      await show(t, changes, enabled: false, dark: true);
      expect(shapes(t).map((e) => e.$2), [0x80505050, 0x29ffffff]);
    },
  );

  testWidgets(
    'keyboard focus and reduced motion reach the endpoint immediately',
    (t) async {
      final changes = <bool>[];
      await show(t, changes, reduce: true);
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pumpAndSettle();
      expect(shapes(t).first.$1.width, 54);
      await t.sendKeyEvent(LogicalKeyboardKey.space);
      await t.pump();
      expect(changes, [true]);
      expect(thumb(t), const Rect.fromLTWH(25, 14, 20, 20));
    },
  );
}
