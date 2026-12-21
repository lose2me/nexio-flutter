// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  Widget page(int request, {bool reduce = false}) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduce),
      child: Material(
        child: Column(
          children: [
            const NexioTile("Target"),
            Expanded(
              child: NexioPreferenceFocus(
                title: "Target",
                request: request,
                child: const SingleChildScrollView(
                  child: Column(
                    children: [
                      SizedBox(height: 1000),
                      NexioTile("Target"),
                      SizedBox(height: 1000),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  testWidgets('the outer header cannot cancel the inner preference scroll', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NexioPreferenceFocus(
            title: 'A result',
            request: 4,
            child: NestedScrollView(
              headerSliverBuilder: (c, scrolled) => [
                const SliverAppBar(
                  pinned: true,
                  expandedHeight: 116,
                  title: Text('Top'),
                ),
              ],
              body: PageView(
                children: [
                  SingleChildScrollView(
                    primary: true,
                    child: const Column(
                      children: [
                        SizedBox(height: 950),
                        NexioTile('A result'),
                        SizedBox(height: 900),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('A result').hitTestable(), findsOneWidget);
    expect(t.getCenter(find.text('A result')).dy, inExclusiveRange(100, 560));
  });

  final row = find.text('Target').last;
  final pulse = find.descendant(
    of: find.byType(NexioPreferenceFocus),
    matching: find.byType(FadeTransition),
  );
  testWidgets(
    'only the destination pane scrolls and replays exactly two highlights',
    (t) async {
      await t.pumpWidget(page(1));
      expect(t.getTopLeft(row).dy, greaterThan(600));
      await t.pump();
      await t.pump(const Duration(milliseconds: 260));
      await t.pump();
      expect(t.getTopLeft(row).dy, inInclusiveRange(160, 460));
      expect(pulse, findsOneWidget);
      double alpha() => t.widget<FadeTransition>(pulse).opacity.value;
      for (final value in [1, 0, 1, 0]) {
        await t.pump(const Duration(milliseconds: 210));
        expect(alpha(), closeTo(value, .001));
      }
      await t.pumpAndSettle();
      expect(alpha(), 0);
      await t.pumpWidget(page(2));
      await t.pump();
      await t.pump(const Duration(milliseconds: 210));
      expect(alpha(), closeTo(1, .001));
      await t.pumpAndSettle();
    },
  );

  testWidgets('reduced motion reveals the row without a pulse', (t) async {
    await t.pumpWidget(page(1, reduce: true));
    await t.pump();
    expect(t.getTopLeft(row).dy, lessThan(500));
    expect(t.widget<FadeTransition>(pulse).opacity.value, 0);
    expect(t.binding.transientCallbackCount, 0);
  });
}
