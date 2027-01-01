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
    Color? accent = Colors.blue,
    GlassControl? control,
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
            accent: accent,
            control: control,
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
  for (final direction in TextDirection.values) {
    testWidgets('trailing action follows its panel in $direction', (t) async {
      final field = find.byType(TextField);
      final action = find.text('Cancel');
      var taps = 0;
      Widget search(bool visible, {bool reduced = false}) => MaterialApp(
        home: Material(
          child: MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: Directionality(
              textDirection: direction,
              child: Center(
                child: SizedBox(
                  width: 310,
                  child: GlassBud.trailing(
                    visible: visible,
                    material: GlassMaterial.solid,
                    size: const Size.square(50),
                    spacing: const EdgeInsetsDirectional.only(
                      start: 10,
                      end: 2,
                    ),
                    panel: const SizedBox(height: 50, child: TextField()),
                    child: GestureDetector(
                      onTap: () => taps++,
                      behavior: HitTestBehavior.opaque,
                      child: Center(child: Text('Cancel')),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpWidget(search(false));
      final initial = t.getRect(field);
      await t.enterText(field, 'test');
      final editable = t.state<EditableTextState>(find.byType(EditableText));
      await t.pumpWidget(search(true));
      await t.pump(const Duration(milliseconds: 85));
      final partial = t.getRect(field);
      expect(partial.width, inExclusiveRange(248, 310));
      expect(action.hitTestable(), findsNothing);
      await t.pumpWidget(search(false));
      await t.pump(const Duration(milliseconds: 50));
      await t.pumpWidget(search(true));
      await t.pumpAndSettle();
      expect(t.getSize(field).width, 248);
      final left = direction == TextDirection.ltr;
      expect(
        t.getCenter(action).dx,
        left ? initial.right - 27 : initial.left + 27,
      );
      expect(
        t.state<EditableTextState>(find.byType(EditableText)),
        same(editable),
      );
      expect(editable.widget.focusNode.hasFocus, isTrue);
      expect(find.text('test'), findsOneWidget);
      await t.tap(action);
      expect(taps, 1);
      await t.pumpWidget(search(false));
      await t.pump(const Duration(milliseconds: 25));
      expect(action.hitTestable(), findsNothing);
      await t.pumpWidget(search(false, reduced: true));
      expect(t.getRect(field), initial);
      expect(action, findsNothing);
      await t.pumpWidget(search(true, reduced: true));
      expect(t.getSize(field).width, 248);
      await t.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('the liquid lens stays mounted across changing spring frames', (
    t,
  ) async {
    await t.pumpWidget(page(false, material: GlassMaterial.liquid));
    await t.pumpWidget(page(true, material: GlassMaterial.liquid));
    await t.pump(const Duration(milliseconds: 65));
    final lens = find.byType(SoftGlass);
    final first = t.widget<SoftGlass>(lens);
    expect(first.control, GlassControl.button);
    expect(first.shadow, isFalse);
    expect(first.tint, Colors.blue.withValues(alpha: .65));
    expect(find.byType(ImageFiltered), findsNothing);
    final initial = t.getCenter(label);
    final body = t.widget<GlassMelt>(find.byType(GlassMelt)).first;
    final scale = body.height / 44;
    final p = (scale - .32) / .68;
    expect(initial.dy - 300, closeTo(68 * (1 - scale) + 14 * (1 - p), .01));
    expect(label.hitTestable(), findsNothing);
    await t.pump(const Duration(milliseconds: 110));
    expect(t.widget<SoftGlass>(lens), same(first));
    expect(t.getCenter(label).dy, lessThan(initial.dy));
    expect(find.byType(ImageFiltered), findsNothing);
    final fade = find.ancestor(
      of: label,
      matching: find.byType(FadeTransition),
    );
    expect(
      t.widget<FadeTransition>(fade.first).opacity.value,
      inExclusiveRange(0, 1),
    );
    await t.pumpAndSettle();
    expect(t.widget<SoftGlass>(lens), same(first));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('neutral side buds keep their icon blur and resting tint', (
    t,
  ) async {
    await t.pumpWidget(page(true, accent: null, source: AxisDirection.right));
    await t.pump(const Duration(milliseconds: 145));
    final id = find.byType(ImageFiltered);
    expect(t.widget<ImageFiltered>(id).enabled, isTrue);
    final lens = t.widget<SoftGlass>(find.byType(SoftGlass));
    expect(lens.control, isNull);
    expect(lens.shadow, isTrue);
    await t.pumpAndSettle();
    expect(t.widget<ImageFiltered>(id).enabled, isFalse);
  });

  testWidgets('a paired icon uses the adjacent button lens and tint', (
    t,
  ) async {
    await t.pumpWidget(
      page(
        true,
        accent: null,
        source: AxisDirection.right,
        control: GlassControl.button,
      ),
    );
    await t.pumpAndSettle();
    final lens = t.widget<SoftGlass>(find.byType(SoftGlass));
    expect(lens.control, GlassControl.button);
    expect(lens.shadow, isTrue);
    expect(lens.tint, Colors.white.withValues(alpha: .55));
    expect(lens.blur, 6);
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
      expect(find.byType(ImageFiltered), findsNothing);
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
