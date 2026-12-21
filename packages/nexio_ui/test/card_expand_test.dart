// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  const key = ValueKey('fold');
  const tile = ValueKey('tile');
  int builds = 0;
  Widget view(bool visible, {bool reduced = false, bool fade = true}) =>
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Align(
            alignment: Alignment.topCenter,
            child: NexioCardExpand(
              key: key,
              visible: visible,
              fade: fade,
              builder: (context) {
                builds++;
                return const SizedBox(height: 200, width: 250, key: tile);
              },
            ),
          ),
        ),
      );

  testWidgets(
    'content is lazy and the 180ms fade finishes before the 420ms blur',
    (t) async {
      builds = 0;
      await t.pumpWidget(view(false));
      expect(builds, 0);
      expect(find.byKey(tile), findsNothing);
      await t.pumpWidget(view(true));
      await t.pump(const Duration(milliseconds: 80));
      expect(t.getSize(find.byKey(key)).height, inExclusiveRange(10, 185));
      expect(t.getTopLeft(find.byKey(tile)).dy, 0);
      final filter = find.descendant(
        of: find.byKey(key),
        matching: find.byType(ImageFiltered),
      );
      final fade = find.descendant(
        of: find.byKey(key),
        matching: find.byType(Opacity),
      );
      expect(t.widget<Opacity>(fade).opacity, inExclusiveRange(0, 1));
      expect(t.widget<ImageFiltered>(filter).enabled, isTrue);
      await t.pump(const Duration(milliseconds: 140));
      expect(t.widget<Opacity>(fade).opacity, 1);
      expect(t.widget<ImageFiltered>(filter).enabled, isTrue);
      await t.pumpAndSettle();
      expect(t.widget<ImageFiltered>(filter).enabled, isFalse);
      expect(t.getSize(find.byKey(key)).height, 200);
      expect(builds, 1);
      await t.pumpWidget(view(false));
      await t.pump(const Duration(milliseconds: 95));
      expect(t.getSize(find.byKey(key)).height, inExclusiveRange(0, 190));
      expect(find.byKey(tile), findsOneWidget);
      await t.pumpAndSettle();
      expect(find.byKey(tile), findsNothing);
      expect(t.getSize(find.byKey(key)).height, 0);
    },
  );

  testWidgets(
    'a reversal starts at the current height and reduced motion stops all tickers',
    (t) async {
      await t.pumpWidget(view(true));
      await t.pumpWidget(view(false));
      await t.pump(const Duration(milliseconds: 64));
      final height = t.getSize(find.byKey(key)).height;
      await t.pumpWidget(view(true, fade: false));
      expect(t.getSize(find.byKey(key)).height, height);
      await t.pump(const Duration(milliseconds: 60));
      expect(t.getSize(find.byKey(key)).height, greaterThan(0));
      await t.pumpWidget(view(true, reduced: true));
      expect(t.getSize(find.byKey(key)).height, 200);
      await t.pumpWidget(view(false, reduced: true));
      expect(find.byKey(tile), findsNothing);
      await t.pumpWidget(view(true, reduced: true));
      expect(t.getSize(find.byKey(key)).height, 200);
      expect(t.binding.transientCallbackCount, 0);
    },
  );

  testWidgets(
    'the last row of a tall revealed card stays hittable when scrolled',
    (t) async {
      int taps = 0;
      Widget tall(bool visible) => MaterialApp(
        home: SingleChildScrollView(
          child: NexioCardExpand(
            visible: visible,
            builder: (_) => Column(
              children: [
                const SizedBox(height: 19000),
                GestureDetector(
                  key: tile,
                  onTap: () => taps++,
                  behavior: HitTestBehavior.opaque,
                  child: const SizedBox(width: 120, height: 60),
                ),
              ],
            ),
          ),
        ),
      );
      await t.pumpWidget(tall(false));
      await t.pumpWidget(tall(true));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(tile));
      await t.pumpAndSettle();
      await t.tap(find.byKey(tile));
      expect(taps, 1);
    },
  );
}
