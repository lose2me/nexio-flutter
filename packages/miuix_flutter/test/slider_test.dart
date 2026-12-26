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
    double threshold = .013,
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
                    snapThreshold: threshold,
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

  testWidgets('snap distance is configurable and never hides the ends', (
    tester,
  ) async {
    await open(tester, threshold: .05);
    await tester.tapAt(tester.getCenter(bar) + const Offset(9, 0));
    await tester.pumpAndSettle();
    expect(value, .5);
    await tester.tapAt(tester.getCenter(bar) + const Offset(24, 0));
    await tester.pumpAndSettle();
    expect(value, greaterThan(.55));
    await open(tester, threshold: 0);
    await tester.tapAt(tester.getCenter(bar) + const Offset(2, 0));
    await tester.pumpAndSettle();
    expect(value, greaterThan(.5));
  });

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
  testWidgets('keyboard can leave the snap point one step at a time', (
    tester,
  ) async {
    await open(tester, divisions: 100, threshold: .05);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    for (int i = 1; i <= 6; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(value, closeTo(.5 + i * .01, .0001));
    }
  });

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
