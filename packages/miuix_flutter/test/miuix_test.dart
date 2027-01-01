import 'dart:ui' as ui;
import 'package:flutter/gestures.dart' show DragStartBehavior;
// Keep the same Material types on Flutter OH 3.44 and newer Flutter SDKs.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miuix_flutter/miuix_flutter.dart';

void main() {
  testWidgets('fromDown preserves taps and springs back on short content', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.gestureSettings = const ui.GestureSettings(physicalTouchSlop: 8);
    addTearDown(t.view.reset);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    int taps = 0;
    await t.pumpWidget(
      MaterialApp(
        home: SingleChildScrollView(
          controller: scroll,
          physics: MiuixBounce.fromDown,
          dragStartBehavior: DragStartBehavior.down,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => taps++,
            child: const SizedBox(height: 150),
          ),
        ),
      ),
    );
    const start = Offset(60, 50);
    final tap = await t.startGesture(start);
    await tap.moveBy(const Offset(0, 5));
    await tap.up();
    await t.pumpAndSettle();
    expect(taps, 1);
    expect(scroll.offset, 0);

    final drag = await t.startGesture(start);
    await drag.moveBy(const Offset(0, 5));
    await drag.moveBy(const Offset(0, 7));
    await t.pump();
    expect(scroll.offset, closeTo(-12, .01));
    await drag.up();
    await t.pumpAndSettle();
    expect(scroll.offset, 0);
    expect(taps, 1);
  });

  testWidgets(
    'gradient fallback retains its content and honors zero strength',
    (tester) async {
      final key = GlobalKey();
      Future<void> pump(double sigma, bool reverse) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ProgressiveBlur(
                style: ProgressiveBlurStyle.coui,
                bands: 5,
                reverse: reverse,
                sigma: sigma,
                child: Center(child: TextField(key: key)),
              ),
            ),
          ),
        );
      }

      await pump(6, false);
      expect(find.byType(BackdropFilter), findsNWidgets(5));
      await tester.enterText(find.byType(TextField), 'Course');
      await pump(5, true);
      expect(find.text('Course'), findsOneWidget);
      await pump(0, false);
      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.text('Course'), findsOneWidget);
    },
  );
  testWidgets('radial fallback keeps a clear edge when reversed or switched', (
    tester,
  ) async {
    const field = TextField();
    for (final style in [
      ProgressiveBlurStyle.radial,
      ProgressiveBlurStyle.coui,
      ProgressiveBlurStyle.radial,
    ]) {
      for (final reverse in [false, true]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ProgressiveBlur(
                style: style,
                bands: 8,
                sigma: 5.4,
                reverse: reverse,
                tintOpacity: 0,
                child: field,
              ),
            ),
          ),
        );
        final layers = tester.widgetList<BackdropFilter>(
          find.byType(BackdropFilter),
        );
        expect(layers, hasLength(8));
        ui.ImageFilter at(double u) {
          final sigma = 5.4 * (u * u * (3 - 2 * u));
          return ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma);
        }

        expect(layers.first.filter, at(reverse ? 1 / 16 : 15 / 16));
        expect(layers.last.filter, at(reverse ? 15 / 16 : 1 / 16));
        expect(find.byWidget(field), findsOneWidget);
      }
    }
  });
  testWidgets(
    'zero sigma skips all backdrop reads and preserves the chosen tint',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ProgressiveBlur(
              sigma: 0,
              color: Colors.black,
              tintOpacity: .32,
            ),
          ),
        ),
      );
      expect(find.byType(BackdropFilter), findsNothing);
      final surface = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(ProgressiveBlur),
          matching: find.byType(DecoratedBox),
        ),
      );
      final tint =
          (surface.decoration as BoxDecoration).gradient as LinearGradient;
      expect(tint.colors.first.a, .32);
      expect(tint.colors.last.a, 0);
    },
  );
  testWidgets('a protected header shares a single full-strength backdrop', (
    tester,
  ) async {
    for (final style in [
      ProgressiveBlurStyle.radial,
      ProgressiveBlurStyle.coui,
    ]) {
      for (final reverse in [false, true]) {
        await tester.pumpWidget(
          MaterialApp(
            home: SizedBox.expand(
              child: ProgressiveBlur(
                bands: 8,
                sigma: 6,
                fadeStart: .625,
                style: style,
                reverse: reverse,
              ),
            ),
          ),
        );
        final layers = find.byType(BackdropFilter);
        expect(layers, findsNWidgets(4));
        final full = reverse ? layers.last : layers.first;
        expect(
          tester.widget<BackdropFilter>(full).filter,
          ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6),
        );
        expect(
          tester.getSize(full).height,
          tester.getSize(find.byType(ProgressiveBlur)).height * .625,
        );
        final tint =
            tester
                    .widget<DecoratedBox>(
                      find.descendant(
                        of: find.byType(ProgressiveBlur),
                        matching: find.byType(DecoratedBox),
                      ),
                    )
                    .decoration
                as BoxDecoration;
        expect((tint.gradient as LinearGradient).stops, [.625, 1]);
      }
    }
  });
  testWidgets('tap and drag each emit one change', (tester) async {
    final changes = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, refresh) => MiuixSwitch(
              value: changes.lastOrNull ?? false,
              onChanged: (v) => refresh(() => changes.add(v)),
            ),
          ),
        ),
      ),
    );
    final target = find.byType(MiuixSwitch);
    await tester.tap(target);
    await tester.pumpAndSettle();
    expect(changes, [true]);
    await tester.drag(target, const Offset(-75, 0));
    await tester.pumpAndSettle();
    expect(changes, [true, false]);
  });
  testWidgets('progressive header and segment selection', (tester) async {
    int value = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProgressiveBlur(
            bands: 3,
            child: MiuixSegments(
              options: const {0: 'A', 1: 'B'},
              value: value,
              onChanged: (v) => value = v,
            ),
          ),
        ),
      ),
    );
    expect(find.byType(BackdropFilter), findsNWidgets(3));
    await tester.tap(find.text('B'));
    expect(value, 1);
  });
}
