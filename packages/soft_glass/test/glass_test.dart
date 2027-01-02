// Keep the same Material types on Flutter OH 3.44 and newer Flutter SDKs.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soft_glass/soft_glass.dart';

void main() {
  testWidgets('a solid action follows an external press without sampling', (
    t,
  ) async {
    await t.pumpWidget(
      const MaterialApp(
        home: SoftGlass(
          control: GlassControl.action,
          material: GlassMaterial.solid,
          tint: Color(0xff197eea),
          pressLight: (position: Offset(.25, .5), radius: 3.0, progress: 1.0),
          child: SizedBox(width: 240, height: 48),
        ),
      ),
    );
    final surface = find.descendant(
      of: find.byType(SoftGlass),
      matching: find.byType(DecoratedBox),
    );
    final paint = t.widget<DecoratedBox>(surface).decoration as ShapeDecoration;
    expect(paint.color, isNull);
    final gradient = paint.gradient! as RadialGradient;
    expect(gradient.center, const Alignment(-.5, 0));
    expect(gradient.radius, 3);
    expect(gradient.colors.first.g, greaterThan(gradient.colors.last.g));
    expect(
      t.widget<BackdropFilter>(find.byType(BackdropFilter)).enabled,
      isFalse,
    );
  });

  testWidgets('page transforms leave a solid control alone', (t) async {
    final move = ValueNotifier(0.0);
    addTearDown(move.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: GlassMotion(
          motion: move,
          child: const SoftGlass(
            material: GlassMaterial.solid,
            control: GlassControl.button,
            child: SizedBox.square(dimension: 52),
          ),
        ),
      ),
    );
    final before = t.widget<BackdropFilter>(find.byType(BackdropFilter));
    move.value = 20;
    await t.pump();
    expect(t.widget<BackdropFilter>(find.byType(BackdropFilter)), same(before));
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('only explicitly linked surfaces share live backdrop input', (
    t,
  ) async {
    final key = BackdropKey();
    const shape = SizedBox.square(dimension: 52);
    await t.pumpWidget(
      MaterialApp(
        home: BackdropGroup(
          child: Row(
            children: [
              const SoftGlass(child: shape),
              SoftGlass(backdropGroupKey: key, child: shape),
              SoftGlass(backdropGroupKey: key, child: shape),
            ],
          ),
        ),
      ),
    );
    final filters = t
        .widgetList<BackdropFilter>(find.byType(BackdropFilter))
        .toList();
    expect(filters.map((filter) => filter.backdropGroupKey), [null, key, key]);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('floating controls use a smaller blur and an outer shadow', (
    tester,
  ) async {
    const child = SizedBox(width: 100, height: 56);
    expect(const SoftGlass(child: child).blur, 12);
    for (final control in GlassControl.values) {
      final glass = SoftGlass(control: control, child: child);
      expect(glass.blur, 6);
      expect(GlassMaterial.liquid.blurFor(glass.blur), 4);
      expect(SoftGlass(control: control, blur: 0, child: child).blur, 0);
      await tester.pumpWidget(MaterialApp(home: Center(child: glass)));
      // The shadow sits outside the clipped lens and can be disabled.
      final shadow = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.child is ClipRSuperellipse,
      );
      expect(tester.widget<CustomPaint>(shadow).painter, isNotNull);
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SoftGlass(control: control, shadow: false, child: child),
          ),
        ),
      );
      expect(tester.widget<CustomPaint>(shadow).painter, isNull);
    }
  });

  testWidgets('moving a button between bars invalidates its shadow', (
    tester,
  ) async {
    Future<CustomPainter> shadow(GlassControl control) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SoftGlass(
              control: control,
              child: const SizedBox.square(dimension: 42),
            ),
          ),
        ),
      );
      final panel = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.child is ClipRSuperellipse,
      );
      return tester.widget<CustomPaint>(panel).painter!;
    }

    final dock = await shadow(GlassControl.button);
    final toolbar = await shadow(GlassControl.toolbar);
    expect(toolbar.shouldRepaint(dock), isTrue);
    expect(dock.shouldRepaint(toolbar), isTrue);
    expect(
      (await shadow(GlassControl.toolbar)).shouldRepaint(toolbar),
      isFalse,
    );
  });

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

  test('the menu adds eight blur steps to the active material', () {
    for (final material in GlassMaterial.values) {
      double radius(double value) => SoftGlass(
        material: material,
        control: GlassControl.menu,
        menuProgress: value,
        child: const SizedBox(),
      ).effectiveBlur;
      final base = material.blurFor(6);
      expect(radius(0), base);
      expect(radius(.03), base);
      expect(radius(.5), base == 0 ? 0 : base + 3);
      expect(radius(1), base == 0 ? 0 : base + 6);
    }
  });

  testWidgets(
    'one live filter keeps the draft mounted and turns off for solid fill',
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
        final layer = tester.widget<BackdropFilter>(
          find.byType(BackdropFilter),
        );
        expect(layer.enabled, mode != GlassMaterial.solid);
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
