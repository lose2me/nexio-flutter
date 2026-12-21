// Keep the same Material types on Flutter OH 3.44 and newer Flutter SDKs.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  late Set<int> selection;
  Future<void> mount(
    WidgetTester t, {
    bool multiple = true,
    bool rtl = false,
  }) async {
    selection = {1};
    await t.pumpWidget(
      MaterialApp(
        theme: nexioTheme(),
        home: Scaffold(
          body: Directionality(
            textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
            child: ListView(
              children: [
                StatefulBuilder(
                  builder: (_, update) => NexioRangeGrid(
                    count: 17,
                    columns: 6,
                    multiple: multiple,
                    haptics: false,
                    selection: selection,
                    onChanged: (s) => update(() => selection = s),
                    label: (i) => '$i',
                  ),
                ),
                const SizedBox(height: 1200),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<TestGesture> hold(WidgetTester t, int index) async {
    final finger = await t.startGesture(t.getCenter(find.text('$index')));
    await t.pump(const Duration(milliseconds: 580));
    return finger;
  }

  for (final rtl in [false, true]) {
    testWidgets(
      'a second stroke preserves the first, reverse restores the start set, rtl=$rtl',
      (t) async {
        await mount(t, rtl: rtl);
        await t.tap(find.text('4'));
        await t.pumpAndSettle();
        expect(selection, {1, 4});
        final finger = await hold(t, 9);
        await finger.moveTo(t.getCenter(find.text('6')));
        await t.pump();
        expect(selection, {1, 4, 6, 7, 8, 9});
        await finger.up();
        await t.pumpAndSettle();
        final next = await hold(t, 12);
        await next.moveTo(t.getCenter(find.text('16')));
        await t.pump();
        expect(selection, {1, 4, 6, 7, 8, 9, 12, 13, 14, 15, 16});
        await next.moveTo(t.getCenter(find.text('12')));
        await t.pump();
        expect(selection, {1, 4, 6, 7, 8, 9});
        await next.up();
      },
    );
  }
  testWidgets(
    'vertical scrolling and a stationary long hold do not toggle choices',
    (t) async {
      await mount(t);
      final finger = await hold(t, 6);
      await finger.up();
      await t.pumpAndSettle();
      await t.drag(find.text('13'), const Offset(0, -85));
      await t.pumpAndSettle();
      expect(selection, {1});
      expect(
        t.state<ScrollableState>(find.byType(Scrollable)).position.pixels,
        greaterThan(0),
      );
    },
  );
  testWidgets('a single selection can only be replaced', (t) async {
    await mount(t, multiple: false);
    for (final i in [3, 3, 8]) {
      await t.tap(find.text('$i'));
      await t.pumpAndSettle();
      expect(selection, {i});
    }
  });
}
