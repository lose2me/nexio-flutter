// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soft_glass/soft_glass.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    expect(await GlassMelt.preload(), isNotNull);
  });
  var taps = 0;
  Widget page(
    bool visible, {
    bool reduced = false,
    bool active = true,
    AxisDirection source = AxisDirection.down,
    GlassMaterial material = GlassMaterial.soft,
  }) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: TickerMode(
        enabled: active,
        child: Center(
          child: GlassBud(
            visible: visible,
            source: source,
            size: const Size(76, 44),
            neighbor: const Rect.fromLTWH(-72, 56, 152, 56),
            accent: Colors.blue,
            material: material,
            child: GestureDetector(
              onTap: () => taps++,
              child: const Center(child: Text('Now')),
            ),
          ),
        ),
      ),
    ),
  );
  final label = find.text('Now');
  testWidgets('the liquid lens stays mounted across changing spring frames', (
    t,
  ) async {
    await t.pumpWidget(page(false, material: GlassMaterial.liquid));
    await t.pumpWidget(page(true, material: GlassMaterial.liquid));
    await t.pump(const Duration(milliseconds: 65));
    final lens = find.byType(SoftGlass);
    final first = t.widget<SoftGlass>(lens);
    final initial = t.getCenter(label);
    await t.pump(const Duration(milliseconds: 110));
    expect(t.widget<SoftGlass>(lens), same(first));
    expect(t.getCenter(label).dy, lessThan(initial.dy));
    await t.pumpAndSettle();
    expect(t.widget<SoftGlass>(lens), same(first));
    await t.pumpWidget(const SizedBox());
  });

  for (final source in AxisDirection.values) {
    testWidgets(
      'bud grows from $source, settles at rest and ignores taps during exit',
      (t) async {
        taps = 0;
        await t.pumpWidget(page(false, source: source));
        expect(label, findsNothing);
        await t.pumpWidget(page(true, source: source));
        await t.pump(const Duration(milliseconds: 95));
        final initial = t.getCenter(label);
        const center = Offset(400, 300);
        switch (source) {
          case AxisDirection.up:
            expect(initial.dy, lessThan(280));
          case AxisDirection.down:
            expect(initial.dy, greaterThan(320));
          case AxisDirection.left:
            expect(initial.dx, lessThan(380));
          case AxisDirection.right:
            expect(initial.dx, greaterThan(420));
        }
        await t.pumpAndSettle();
        expect(t.getCenter(label), center);
        await t.tap(label);
        await t.pumpWidget(page(false, source: source));
        await t.pump(const Duration(milliseconds: 90));
        await t.tapAt(t.getCenter(label));
        expect(taps, 1);
        await t.pumpAndSettle();
        expect(label, findsNothing);
      },
    );
  }

  testWidgets('interruptions preserve velocity and position', (t) async {
    await t.pumpWidget(page(true));
    await t.pump(const Duration(milliseconds: 160));
    final mid = t.getCenter(label);
    await t.pumpWidget(page(false));
    expect(t.getCenter(label), mid);
    await t.pump(const Duration(milliseconds: 12));
    expect(t.getCenter(label).dy, lessThan(mid.dy));
    await t.pump(const Duration(milliseconds: 70));
    final back = t.getCenter(label);
    await t.pumpWidget(page(true));
    expect(t.getCenter(label), back);
    await t.pumpAndSettle();
    expect(t.getCenter(label), const Offset(400, 300));
  });

  testWidgets(
    'disabled animations, opaque surfaces and muted tickers settle without a filter',
    (t) async {
      await t.pumpWidget(
        page(true, reduced: true, material: GlassMaterial.solid),
      );
      expect(t.getCenter(label), const Offset(400, 300));
      expect(find.byType(GlassMelt), findsNothing);
      expect(
        t.widget<ImageFiltered>(find.byType(ImageFiltered)).enabled,
        isFalse,
      );
      await t.pumpWidget(page(false, reduced: true));
      expect(label, findsNothing);
      await t.pumpWidget(page(true));
      await t.pump(const Duration(milliseconds: 80));
      await t.pumpWidget(page(true, active: false));
      expect(t.getCenter(label), const Offset(400, 300));
      await t.pumpWidget(page(false, active: false));
      expect(label, findsNothing);
    },
  );

  testWidgets('the neck only paints for separated capsules within reach', (
    t,
  ) async {
    Future<void> draw(double gap, bool paints) async {
      await t.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            children: [
              GlassMelt(
                first: const Rect.fromLTWH(30, 30, 80, 40),
                second: Rect.fromLTWH(10, 70 + gap, 120, 50),
                firstTint: Colors.red,
                secondTint: Colors.blue,
              ),
            ],
          ),
        ),
      );
      await t.pump();
      expect(
        find.descendant(
          of: find.byType(GlassMelt),
          matching: find.byType(CustomPaint),
        ),
        paints ? findsOneWidget : findsNothing,
      );
    }

    await draw(4, true);
    await draw(8, false);
    await draw(42, false);
    await draw(-1, false);
    await draw(0, true);
  });
}
