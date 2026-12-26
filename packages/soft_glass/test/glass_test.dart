// Keep the same Material types on Flutter OH 3.44 and newer Flutter SDKs.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soft_glass/soft_glass.dart';

void main() {
  test('liquid and frosted materials have independent optical settings', () {
    const sizes = [6.0, 12.0, 16.0, 24.0];
    expect(sizes.map(GlassMaterial.liquid.blurFor), [4, 8, 12, 20]);
    expect(sizes.map(GlassMaterial.soft.blurFor), sizes);
    expect(sizes.map(GlassMaterial.frost.blurFor), sizes);
    expect(sizes.map(GlassMaterial.solid.blurFor), everyElement(0));
    expect(GlassMaterial.values.where((m) => m.refracts), [
      GlassMaterial.soft,
      GlassMaterial.liquid,
    ]);
  });

  testWidgets(
    'switching filters preserves a draft and disables both passes for solid fill',
    (tester) async {
      Widget page(GlassMaterial material) => MaterialApp(
        home: Scaffold(
          body: SoftGlass(material: material, child: const TextField()),
        ),
      );
      await tester.pumpWidget(page(GlassMaterial.soft));
      await tester.enterText(find.byType(TextField), 'draft');
      for (final mode in [
        GlassMaterial.solid,
        GlassMaterial.frost,
        GlassMaterial.liquid,
        GlassMaterial.soft,
      ]) {
        await tester.pumpWidget(page(mode));
        expect(find.text('draft'), findsOneWidget);
        final layers = tester.widgetList<BackdropFilter>(
          find.byType(BackdropFilter),
        );
        expect(
          layers.where((layer) => layer.enabled).length,
          mode == GlassMaterial.solid
              ? 0
              : mode == GlassMaterial.frost
              ? 1
              : inInclusiveRange(1, 2),
        );
      }
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('the rim and its thickness do not replace the content', (
    tester,
  ) async {
    Future<void> show(bool rim, double width) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SoftGlass(
            rim: rim,
            edgeThickness: width,
            child: const TextField(),
          ),
        ),
      ),
    );
    final surface = find.byType(SoftGlass);
    bool hasEdge() => tester
        .widgetList<CustomPaint>(
          find.descendant(of: surface, matching: find.byType(CustomPaint)),
        )
        .any((p) => p.child is TextField && p.foregroundPainter != null);
    await show(true, .8);
    await tester.enterText(find.byType(TextField), 'value');
    expect(hasEdge(), isTrue);
    await show(false, 1.5);
    expect(hasEdge(), isFalse);
    await show(true, 1.5);
    expect(hasEdge(), isTrue);
    expect(find.text('value'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a card rim does not require a shader or a backdrop filter', (
    tester,
  ) async {
    for (final mode in [GlassMaterial.solid, GlassMaterial.frost]) {
      for (final card in [false, true]) {
        for (final rim in [false, true]) {
          await tester.pumpWidget(
            MaterialApp(
              home: SoftGlass(
                material: mode,
                card: card,
                rim: rim,
                child: const SizedBox.square(dimension: 80),
              ),
            ),
          );
          final edge = find.byWidgetPredicate(
            (widget) =>
                widget is CustomPaint &&
                widget.child is SizedBox &&
                widget.foregroundPainter != null,
          );
          expect(edge, card && rim ? findsOneWidget : findsNothing);
          expect(
            tester
                .widgetList<BackdropFilter>(find.byType(BackdropFilter))
                .where((layer) => layer.enabled),
            hasLength(mode == GlassMaterial.frost ? 1 : 0),
          );
        }
      }
    }
  });

  for (final material in GlassMaterial.values) {
    testWidgets('surface forwards interaction: $material', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SoftGlass(
              material: material,
              child: GestureDetector(
                onTap: () => tapped = true,
                child: const ColoredBox(
                  color: Colors.blue,
                  child: SizedBox(width: 70, height: 44),
                ),
              ),
            ),
          ),
        ),
      );
      final target = find.byType(SoftGlass);
      // Pointer down and up span different frames on real devices.
      final touch = await tester.startGesture(tester.getCenter(target));
      await tester.pump(const Duration(milliseconds: 80));
      expect(tester.takeException(), isNull);
      await touch.moveBy(const Offset(2, 1));
      await tester.pump(const Duration(milliseconds: 17));
      expect(tester.takeException(), isNull);
      await touch.up();
      await tester.pumpAndSettle();
      expect(tapped, true);
      expect(
        tester
            .widget<BackdropFilter>(find.byType(BackdropFilter).first)
            .enabled,
        material != GlassMaterial.solid,
      );
    });
  }
}
