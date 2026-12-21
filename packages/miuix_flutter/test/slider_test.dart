// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miuix_flutter/miuix_flutter.dart';

void main() {
  double value = .5;
  final saved = <double>[];
  final bar = find.byType(Slider);
  Future<void> open(
    WidgetTester tester, {
    bool rtl = false,
    bool active = true,
    int? divisions,
  }) async {
    value = .5;
    saved.clear();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Directionality(
            textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
            child: Center(
              child: SizedBox(
                width: 280,
                child: StatefulBuilder(
                  builder: (context, update) => MiuixSlider(
                    value: value,
                    mark: .5,
                    divisions: divisions,
                    semanticsLabel: 'Tint',
                    haptics: false,
                    onChanged: active ? (v) => update(() => value = v) : null,
                    onChangeEnd: saved.add,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  for (final rtl in [false, true]) {
    testWidgets(
      'thumb reaches endpoints, snaps to default and reports finish in RTL=$rtl',
      (tester) async {
        await open(tester, rtl: rtl);
        await tester.tapAt(tester.getTopLeft(bar) + const Offset(6, 23));
        await tester.pumpAndSettle();
        expect(value, rtl ? 1 : 0);
        await tester.tapAt(tester.getCenter(bar) + const Offset(2, 0));
        await tester.pumpAndSettle();
        expect(value, .5);
        await tester.drag(bar, const Offset(290, 0));
        await tester.pumpAndSettle();
        expect(value, rtl ? 0 : 1);
        expect(saved, [rtl ? 1 : 0, .5, rtl ? 0 : 1]);
      },
    );
  }
  testWidgets(
    'keyboard steps one division and disabled control ignores drags',
    (tester) async {
      await open(tester, divisions: 4);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(value, .75);
      await open(tester, active: false, divisions: 4);
      await tester.drag(bar, const Offset(-130, 0));
      await tester.pumpAndSettle();
      expect(value, .5);
      expect(saved, isEmpty);
    },
  );
}
