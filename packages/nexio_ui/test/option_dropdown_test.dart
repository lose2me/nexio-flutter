import 'dart:ui' as ui;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  testWidgets(
    'an option description selects its row and never acts as a submenu',
    (t) async {
      int? choice;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NexioOptionDropdown<int>(
              title: 'Level',
              value: 1,
              options: const {0: 'Silent', 1: 'Priority'},
              summaries: const {0: 'No sound', 1: 'Priority contacts only'},
              onChanged: (v) => choice = v,
            ),
          ),
        ),
      );
      expect(find.text('Priority contacts only'), findsNothing);
      await t.tap(find.text('Level'));
      await t.pumpAndSettle();
      expect(find.text('Priority contacts only'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is NexioIcon && w.symbol == NexioSymbol.check,
        ),
        findsOneWidget,
      );
      await t.tap(find.text('No sound'));
      await t.pumpAndSettle();
      expect(choice, 0);
      expect(find.text('No sound'), findsNothing);
    },
  );
  testWidgets('a preference highlights both the selected option and tick', (
    t,
  ) async {
    final theme = nexioTheme(brightness: Brightness.dark);
    await t.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: NexioOptionDropdown<int>(
            title: 'Start',
            value: 1,
            options: const {0: 'Today', 1: 'Timetable'},
            onChanged: (_) {},
          ),
        ),
      ),
    );
    await t.tap(find.text('Start'));
    await t.pumpAndSettle();
    final selected = t.widgetList<Text>(find.text('Timetable'));
    expect(
      selected.map((w) => w.style!.color),
      contains(theme.colorScheme.primary),
    );
    expect(
      t.widget<Text>(find.text('Today')).style!.color,
      theme.colorScheme.onSurface,
    );
    final check = t.widget<NexioIcon>(
      find.byWidgetPredicate(
        (w) => w is NexioIcon && w.symbol == NexioSymbol.check,
      ),
    );
    expect(check.color, theme.colorScheme.primary);
  });

  testWidgets(
    'an action menu has no selected value, can repeat, and can be dismissed',
    (t) async {
      int count = 0;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NexioActionDropdown(
              title: 'Record',
              subtitle: '14:25',
              items: [
                NexioMenuItem('Restore', () => count++),
                NexioMenuItem('Delete', () => count--),
              ],
            ),
          ),
        ),
      );
      for (var i = 0; i < 3; i++) {
        await t.tap(find.text('Record'));
        await t.pumpAndSettle();
        expect(find.text('Restore'), findsOneWidget);
        if (i == 1) {
          await t.tapAt(const Offset(80, 510));
        } else {
          await t.tap(find.text('Restore'));
        }
        await t.pumpAndSettle();
        expect(find.text('Restore'), findsNothing);
      }
      expect(count, 2);
    },
  );

  const surface = ValueKey('dropdown');
  testWidgets(
    'a long list stops after eight rows, a hidden row cannot be drag-selected',
    (t) async {
      int? selected;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NexioOptionDropdown<int>(
              title: 'Provider',
              value: 0,
              options: {for (int i = 0; i < 14; i++) i: 'Name $i'},
              maxHeight: 420,
              onChanged: (v) => selected = v,
              surfaceBuilder: (context, radius, child) =>
                  Material(key: surface, child: child),
            ),
          ),
        ),
      );
      final gesture = await t.startGesture(t.getCenter(find.text('Provider')));
      await t.pump(const Duration(milliseconds: 650));
      await t.pumpAndSettle();
      expect(t.getSize(find.byKey(surface)).height, closeTo(340, 1));
      final last = find.text('Name 9');
      expect(last.hitTestable(), findsNothing);
      await gesture.moveTo(t.getCenter(last));
      await t.pump();
      await gesture.up();
      await t.pumpAndSettle();
      expect(selected, isNull);
      await t.drag(find.text('Name 5'), const Offset(0, -120));
      await t.pumpAndSettle();
      expect(selected, isNull);
      expect(last.hitTestable(), findsOneWidget);
      await t.ensureVisible(find.text('Name 13'));
      await t.pumpAndSettle();
      await t.tap(find.text('Name 13'));
      await t.pumpAndSettle();
      expect(selected, 13);
    },
  );

  testWidgets('a caller can further restrict dropdown height', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NexioActionDropdown(
            title: 'Options',
            maxHeight: 140,
            items: [
              for (int i = 0; i < 6; i++) NexioMenuItem('Item $i', () {}),
            ],
            surfaceBuilder: (context, radius, child) =>
                Material(key: surface, child: child),
          ),
        ),
      ),
    );
    await t.tap(find.text('Options'));
    await t.pumpAndSettle();
    expect(t.getSize(find.byKey(surface)).height, 140);
    expect(find.text('Item 5').hitTestable(), findsNothing);
  });
  late List<int> picked;
  Future<void> show(
    WidgetTester tester, {
    bool disabled = false,
    bool rtl = false,
  }) async {
    picked = [];
    // OverlayPortal inherits its view insets from the root overlay.
    tester.view.viewInsets = FakeViewPadding(
      bottom: 280 * tester.view.devicePixelRatio,
    );
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          resizeToAvoidBottomInset: false,
          body: MediaQuery(
            data: const MediaQueryData(
              size: Size(800, 600),
              displayFeatures: [
                ui.DisplayFeature(
                  bounds: Rect.fromLTWH(390, 0, 20, 600),
                  type: ui.DisplayFeatureType.hinge,
                  state: ui.DisplayFeatureState.unknown,
                ),
              ],
              disableAnimations: true,
            ),
            child: Directionality(
              textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
              child: Padding(
                padding: EdgeInsets.only(left: rtl ? 178 : 412, top: 230),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: 210,
                    child: NexioOptionDropdown<int>(
                      title: 'Layout',
                      value: 1,
                      width: 270,
                      options: const {
                        0: 'Week',
                        1: 'Agenda',
                        2: 'Month',
                        3: 'Day',
                      },
                      onChanged: disabled ? null : picked.add,
                      surfaceBuilder: (c, radius, child) =>
                          Material(key: surface, child: child),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Layout'), warnIfMissed: !disabled);
    await tester.pumpAndSettle();
  }

  for (final rtl in [true, false]) {
    testWidgets('avoid hinge and keyboard, whole trigger opens, rtl=$rtl', (
      tester,
    ) async {
      await show(tester, rtl: rtl);
      final rect = tester.getRect(find.byKey(surface));
      expect(rect.bottom, lessThanOrEqualTo(320));
      if (rtl) {
        expect(rect.right, lessThanOrEqualTo(390));
      } else {
        expect(rect.left, greaterThanOrEqualTo(410));
      }
      expect(find.text('Agenda'), findsNWidgets(2));
      await tester.tap(find.text('Month'));
      await tester.pumpAndSettle();
      expect(picked, [2]);
      expect(find.byKey(surface), findsNothing);
    });
  }

  testWidgets('cancelling or choosing the current item emits no change', (
    tester,
  ) async {
    await show(tester);
    await tester.tap(find.text('Agenda').last);
    await tester.pumpAndSettle();
    expect(picked, isEmpty);
    await tester.tap(find.text('Layout'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(30, 30));
    await tester.pumpAndSettle();
    expect(picked, isEmpty);
    expect(find.byKey(surface), findsNothing);
  });
  testWidgets('phone labels fit on one line and do not flip a fitting menu', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 780);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: nexioTheme(),
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.only(left: 32, right: 32, top: 224),
              child: NexioOptionDropdown<int>(
                title: '精简范围',
                value: 3,
                options: const {0: '原始文本', 1: '精简地点', 2: '精简课程', 3: '精简地点与课程'},
                onChanged: (_) {},
                surfaceBuilder: (c, r, child) =>
                    Material(key: surface, child: child),
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.text('精简地点与课程')).height, lessThan(32));
    final trigger = tester.getRect(find.byType(NexioTile));
    await tester.tap(find.text('精简范围'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byKey(surface)).dy, greaterThan(trigger.top));
    await tester.tapAt(const Offset(30, 30));
    await tester.pumpAndSettle();
  });

  testWidgets(
    'disabled text has one shared color, independent of the prior subtitle or detail alpha',
    (t) async {
      for (final brightness in Brightness.values) {
        final theme = nexioTheme(brightness: brightness);
        await t.pumpWidget(
          MaterialApp(
            theme: theme,
            themeAnimationDuration: Duration.zero,
            home: Scaffold(
              body: const NexioOptionDropdown<int>(
                title: 'Inactive',
                subtitle: 'No selection',
                value: 1,
                options: {1: 'Only option'},
                onChanged: null,
              ),
            ),
          ),
        );
        for (final text in ['Inactive', 'No selection', 'Only option']) {
          expect(
            t.widget<Text>(find.text(text)).style!.color,
            theme.disabledColor,
          );
        }
      }
    },
  );

  testWidgets('disabled preference does not open', (tester) async {
    await show(tester, disabled: true);
    expect(find.byKey(surface), findsNothing);
  });
}
