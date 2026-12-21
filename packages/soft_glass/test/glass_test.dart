// Keep the same Material types on Flutter OH 3.44 and newer Flutter SDKs.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soft_glass/soft_glass.dart';

void main() {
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
