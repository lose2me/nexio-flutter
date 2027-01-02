// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  testWidgets(
    'a description-only menu opens at its trigger and consumes the outside tap',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          theme: nexioTheme(),
          home: const Scaffold(
            body: Align(
              alignment: Alignment.bottomRight,
              child: NexioMorphMenu(
                label: 'Info',
                description: 'A rule across two weeks',
                items: [],
                child: SizedBox.square(
                  dimension: 44,
                  child: NexioIcon(NexioSymbol.info),
                ),
              ),
            ),
          ),
        ),
      );
      final icon = find.byType(NexioIcon);
      await t.tap(icon);
      await t.pumpAndSettle();
      final text = find.text('A rule across two weeks');
      expect(text, findsOneWidget);
      expect(t.getCenter(text).dy, lessThan(t.getCenter(icon).dy));
      await t.tapAt(const Offset(12, 12));
      await t.pumpAndSettle();
      expect(text, findsNothing);
    },
  );
  final button = find.byKey(const ValueKey('button'));
  final primary = find.byKey(const ValueKey('surface'));
  late MenuController controller;
  late List<String> events;
  Future<void> show(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
    bool reduce = false,
    bool glass = false,
    double scale = 1,
    EdgeInsets pad = const EdgeInsets.all(16),
    Alignment alignment = Alignment.topRight,
  }) async {
    controller = MenuController();
    events = [];
    await tester.pumpWidget(
      MaterialApp(
        theme: nexioTheme(brightness: brightness),
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(
              size: const Size(800, 600),
              disableAnimations: reduce,
              textScaler: TextScaler.linear(scale),
            ),
            child: Padding(
              padding: pad,
              child: Align(
                alignment: alignment,
                child: NexioMorphMenu(
                  label: 'More',
                  controller: controller,
                  isolateSubmenuBackdrop: glass,
                  group: NexioMenuGroup("Change view", "Week", [
                    NexioMenuItem(
                      "Default",
                      () => events.add("week"),
                      selected: true,
                    ),
                    NexioMenuItem("Timeline", () => events.add("timeline")),
                  ]),
                  items: [
                    NexioMenuItem("Courses", () => events.add("courses")),
                    NexioMenuItem("Appearance", () => events.add("appearance")),
                  ],
                  surfaceBuilder: (context, radius, child) => RepaintBoundary(
                    key: const ValueKey('panel-image'),
                    child: ClipRRect(
                      key: const ValueKey('surface'),
                      borderRadius: BorderRadius.circular(radius),
                      child: child,
                    ),
                  ),
                  child: const SizedBox.square(
                    key: ValueKey('button'),
                    dimension: 42,
                    child: Icon(Icons.more_vert),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final upward in [false, true]) {
    testWidgets('submenu bounce only stretches its far edge ($upward)', (
      t,
    ) async {
      await show(
        t,
        glass: true,
        alignment: upward ? Alignment.bottomRight : Alignment.topRight,
      );
      controller.open();
      await t.pumpAndSettle();
      await t.tap(find.text('Change view'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 225));
      final panel = find.byKey(const ValueKey('surface')).last;
      final title = find.text('Change view').last;
      final header = t.getCenter(title);
      final left = t.getTopLeft(panel).dx;
      final height = t.getSize(panel).height;
      await t.pumpAndSettle();
      expect(height, greaterThan(t.getSize(panel).height));
      expect(left, closeTo(t.getTopLeft(panel).dx, .01));
      expect((header - t.getCenter(title)).distance, lessThan(.01));
    });

    testWidgets('submenu cuts only its footprint out of live glass ($upward)', (
      t,
    ) async {
      await show(
        t,
        glass: true,
        alignment: upward ? Alignment.bottomRight : Alignment.topRight,
      );
      await t.tap(button);
      await t.pumpAndSettle();
      await t.tap(find.text('Change view'));
      await t.pumpAndSettle();
      final surface = find.byKey(const ValueKey('surface'));
      expect(surface, findsNWidgets(2));
      final clip = find
          .ancestor(of: surface.first, matching: find.byType(ClipPath))
          .first;
      final size = t.getSize(clip);
      final path = t.widget<ClipPath>(clip).clipper!.getClip(size);
      expect(path.contains(size.center(Offset.zero)), isFalse);
      expect(
        path.contains(Offset(size.width / 2, upward ? size.height - 3 : 3)),
        isTrue,
      );
      expect(path.contains(const Offset(-8, -8)), isTrue);
      await t.tap(find.text('Timeline'));
      await t.pumpAndSettle();
      expect(events, ['timeline']);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('a scaled header stays visible until the first row takes over', (
    t,
  ) async {
    await show(t, glass: true, scale: 1.6);
    controller.open();
    await t.pumpAndSettle();
    final row = find
        .ancestor(
          of: find.text('Change view'),
          matching: find.byType(NexioPress),
        )
        .first;
    final folded = t.getSize(row).height + 16;
    await t.tap(find.text('Change view'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 5));
    final panel = find.byKey(const ValueKey('surface')).last;
    expect(t.getSize(panel).height, closeTo(folded, 1.5));
    await t.pumpAndSettle();
    await t.binding.handlePopRoute();
    await t.pump();
    await t.pump(const Duration(milliseconds: 170));
    final materials = t.widgetList<Opacity>(
      find.ancestor(of: panel, matching: find.byType(Opacity)),
    );
    expect(
      materials.any((entry) => entry.opacity > 0 && entry.opacity < 1),
      isTrue,
    );
    final labels = t.widgetList<Opacity>(
      find.ancestor(
        of: find.text('Change view').last,
        matching: find.byType(Opacity),
      ),
    );
    expect(labels.map((o) => o.opacity), everyElement(1));
    await t.pumpAndSettle();
    expect(find.text('Change view'), findsOneWidget);
    expect(events, isEmpty);
  });

  testWidgets('view choices keep neutral text with a primary check', (t) async {
    for (final mode in Brightness.values) {
      await show(t, brightness: mode);
      await t.tap(button);
      await t.pumpAndSettle();
      await t.tap(find.text('Change view'));
      await t.pumpAndSettle();
      final selected = t.widget<Text>(find.text('Default'));
      final other = t.widget<Text>(find.text('Timeline'));
      expect(selected.style!.color, other.style!.color);
      expect(
        selected.style!.color,
        mode == Brightness.dark
            ? const Color(0xffe8e4de)
            : const Color(0xff1a1a1a),
      );
      final check = t.widget<NexioIcon>(
        find.byWidgetPredicate(
          (w) => w is NexioIcon && w.symbol == NexioSymbol.check,
        ),
      );
      expect(check.color, nexioTheme(brightness: mode).colorScheme.primary);
      controller.close();
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('discarding an unopened menu allocates no late ticker', (
    tester,
  ) async {
    await show(tester);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'the near edge stays attached to toolbar triggers inside the normal gutter',
    (tester) async {
      for (final align in [Alignment.topRight, Alignment.bottomRight]) {
        await show(
          tester,
          pad: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          alignment: align,
        );
        final trigger = tester.getRect(button);
        await tester.tap(button);
        await tester.pumpAndSettle();
        final actual = tester.getRect(primary);
        expect(
          align == Alignment.topRight ? actual.topRight : actual.bottomRight,
          align == Alignment.topRight ? trigger.topRight : trigger.bottomRight,
        );
        controller.close();
        await tester.pumpAndSettle();
      }
    },
  );

  testWidgets('springs grow from the anchor and preserve final text layout', (
    tester,
  ) async {
    await show(tester);
    final trigger = tester.getRect(button);
    double progress() =>
        (tester.widget<ClipRRect>(primary).child! as NexioMenuPanel).progress;
    await tester.tap(button);
    await tester.pump();
    expect(tester.getRect(primary), trigger);
    expect(progress(), 0);
    await tester.pump(const Duration(milliseconds: 90));
    expect(progress(), inExclusiveRange(0, 1));
    expect(tester.getSize(primary).width, inExclusiveRange(42, 200));
    final labelSize = tester.getSize(find.text('Change view'));
    await tester.pumpAndSettle();
    expect(tester.getTopRight(primary), trigger.topRight);
    expect(progress(), 1);
    expect(tester.getSize(primary).width, 200);
    expect(tester.getSize(find.text('Change view')), labelSize);
    await tester.tap(find.text("Change view"));
    await tester.pumpAndSettle();
    expect(primary, findsNWidgets(2));
    expect(
      tester.getTopRight(primary.last),
      trigger.topRight + const Offset(0, 8),
    );
    await tester.tap(find.text("Timeline"));
    await tester.pump();
    expect(events, ["timeline"]);
    await tester.pumpAndSettle();
    expect(primary, findsNothing);
    expect(controller.isOpen, isFalse);
  });
  testWidgets('back, escape and outside taps dismiss without selection', (
    tester,
  ) async {
    await show(tester);
    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change view'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(controller.isOpen, isTrue);
    expect(primary, findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(primary, findsNothing);
    controller.open();
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(150, 150));
    await tester.pumpAndSettle();
    expect(controller.isOpen, isFalse);
    expect(events, isEmpty);
  });
  testWidgets('short screens scroll and can expand above the trigger', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 220);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await show(tester, scale: 1.8, alignment: Alignment.bottomRight);
    final trigger = tester.getRect(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(tester.getBottomRight(primary), trigger.bottomRight);
    expect(tester.getTopLeft(primary).dy, greaterThanOrEqualTo(8));
    await tester.ensureVisible(find.text('Appearance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    expect(events, ['appearance']);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'reduced motion opens in one frame and closes after a single action',
    (tester) async {
      await show(tester, reduce: true);
      await tester.tap(button);
      await tester.pump();
      expect(tester.getSize(primary).width, 200);
      await tester.tap(find.text("Courses"));
      await tester.pump();
      expect(events, ['courses']);
      expect(primary, findsNothing);
    },
  );
  testWidgets('dragging from the button chooses the row at release', (
    tester,
  ) async {
    await show(tester);
    final drag = await tester.startGesture(tester.getCenter(button));
    await tester.pump(const Duration(milliseconds: 570));
    await tester.pumpAndSettle();
    await drag.moveTo(tester.getCenter(find.text("Appearance")));
    await tester.pump();
    await drag.up();
    await tester.pumpAndSettle();
    expect(events, ['appearance']);
    expect(controller.isOpen, isFalse);
  });
  testWidgets('a slide inside an open menu selects on release without a hold', (
    t,
  ) async {
    await show(t);
    controller.open();
    await t.pumpAndSettle();
    final slide = await t.startGesture(t.getCenter(find.text('Courses')));
    await slide.moveTo(t.getCenter(find.text('Appearance')));
    await t.pump();
    expect(events, isEmpty);
    await slide.up();
    await t.pumpAndSettle();
    expect(events, ['appearance']);
    expect(controller.isOpen, isFalse);
  });
  testWidgets('a pressed panel grows without losing the pending tap', (
    t,
  ) async {
    await show(t);
    controller.open();
    await t.pumpAndSettle();
    final corner = t.getTopRight(primary);
    final tap = await t.startGesture(t.getCenter(find.text('Courses')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 135));
    expect(t.getTopRight(primary).dx, closeTo(corner.dx + 4, .25));
    await tap.up();
    await t.pumpAndSettle();
    expect(events, ['courses']);
    expect(controller.isOpen, isFalse);
  });
  testWidgets('one highlight slides between rows and fades after cancel', (
    t,
  ) async {
    await show(t);
    controller.open();
    await t.pumpAndSettle();
    final image = t.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('panel-image')),
    );
    final from = t.getCenter(find.text('Courses'));
    final to = t.getCenter(find.text('Appearance'));
    final middle = (from.dy + to.dy) / 2 - t.getTopLeft(primary).dy;
    // Sample inside the left margin just above and below the row boundary.
    // Only the moving mask paints both points in the same frame.
    Future<void> sample(bool above, bool below) async {
      await t.runAsync(() async {
        final frame = await image.toImage();
        final data = (await frame.toByteData())!;
        bool painted(int dy) =>
            data.getUint8(((middle.round() + dy) * frame.width + 20) * 4 + 3) >
            8;
        expect((painted(-5), painted(5)), (above, below));
        frame.dispose();
      });
    }

    final slide = await t.startGesture(from);
    await t.pump();
    await t.pump(const Duration(milliseconds: 120));
    await sample(true, false);
    await slide.moveTo(to);
    await t.pump();
    await t.pump(const Duration(milliseconds: 55));
    await sample(true, true);
    await t.pumpAndSettle();
    await sample(false, true);
    await slide.cancel();
    await t.pumpAndSettle();
    await sample(false, false);
    expect(events, isEmpty);
    expect(controller.isOpen, isTrue);
  });

  testWidgets('changing direction quickly selects the final row only', (
    t,
  ) async {
    await show(t);
    controller.open();
    await t.pumpAndSettle();
    final first = t.getCenter(find.text('Courses'));
    final last = t.getCenter(find.text('Appearance'));
    final slide = await t.startGesture(first);
    for (final point in [last, first, last, first]) {
      await slide.moveTo(point);
      await t.pump(const Duration(milliseconds: 24));
    }
    await slide.up();
    await t.pumpAndSettle();
    expect(events, ['courses']);
    expect(controller.isOpen, isFalse);
  });
  testWidgets('leaving or cancelling the panel cannot execute a row', (
    t,
  ) async {
    await show(t);
    controller.open();
    await t.pumpAndSettle();
    for (final cancel in [false, true]) {
      final slide = await t.startGesture(t.getCenter(find.text('Courses')));
      await slide.moveTo(t.getCenter(find.text('Appearance')));
      await t.pump();
      if (cancel) {
        await slide.cancel();
      } else {
        await slide.moveTo(const Offset(5, 500));
        await slide.up();
      }
      await t.pumpAndSettle();
      expect(events, isEmpty);
      expect(controller.isOpen, isTrue);
    }
  });
  testWidgets('holding on the header opens once and sliding back folds once', (
    t,
  ) async {
    await show(t, glass: true);
    controller.open();
    await t.pumpAndSettle();
    final slide = await t.startGesture(t.getCenter(find.text('Courses')));
    final parent = t.getCenter(find.text('Change view'));
    await slide.moveTo(parent);
    await t.pump(const Duration(milliseconds: 300));
    await slide.moveBy(const Offset(0, 10));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Timeline'), findsNothing);
    await t.pump(const Duration(milliseconds: 210));
    await t.pumpAndSettle();
    await slide.moveTo(parent);
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('Timeline'), findsOneWidget);
    await slide.moveTo(t.getCenter(find.text('Timeline')));
    await slide.moveTo(parent);
    await t.pump(const Duration(milliseconds: 510));
    await t.pumpAndSettle();
    expect(find.text('Timeline'), findsNothing);
    await slide.up();
    await t.pumpAndSettle();
    expect(find.text('Timeline'), findsNothing);
    expect(controller.isOpen, isTrue);
    expect(events, isEmpty);
  });

  testWidgets('dragging can enter and select a second-level option', (
    tester,
  ) async {
    await show(tester, glass: true);
    final drag = await tester.startGesture(tester.getCenter(button));
    await tester.pump(const Duration(milliseconds: 550));
    await tester.pumpAndSettle();
    await drag.moveTo(tester.getCenter(find.text('Change view')));
    await tester.pump(const Duration(milliseconds: 550));
    await tester.pumpAndSettle();
    await drag.moveTo(tester.getCenter(find.text("Timeline")));
    await tester.pump();
    await drag.up();
    await tester.pumpAndSettle();
    expect(events, ['timeline']);
    expect(controller.isOpen, isFalse);
  });

  testWidgets('reopening during a submenu fade leaves one working surface', (
    t,
  ) async {
    await show(t, glass: true);
    controller.open();
    await t.pumpAndSettle();
    await t.tap(find.text('Change view'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 70));
    expect(find.text('Timeline'), findsOneWidget);
    controller.close();
    await t.pump();
    await t.pump(const Duration(milliseconds: 65));
    controller.open();
    await t.pumpAndSettle();
    expect(find.text('Timeline'), findsNothing);
    expect(find.byKey(const ValueKey('surface')), findsOneWidget);
    await t.tap(find.text('Courses'));
    await t.pumpAndSettle();
    expect(events, ['courses']);
  });

  testWidgets('a new request interrupts closing and reuses the overlay', (
    tester,
  ) async {
    await show(tester);
    controller.open();
    await tester.pumpAndSettle();
    controller.close();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 65));
    final w = tester.getSize(primary).width;
    expect(w, inExclusiveRange(42, 200));
    controller.open();
    await tester.pump();
    expect(tester.getSize(primary).width, closeTo(w, .01));
    await tester.pumpAndSettle();
    expect(primary, findsOneWidget);
    expect(controller.isOpen, isTrue);
    controller.close();
    await tester.pumpAndSettle();
    expect(primary, findsNothing);
  });
}
