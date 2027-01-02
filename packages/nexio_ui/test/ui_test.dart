// Keep the same Material types on Flutter OH 3.44 and newer Flutter SDKs.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  testWidgets(
    'reduced motion keeps the action still and a disabled action unlit',
    (t) async {
      NexioButtonLight? light;
      const face = Key('button-face');
      Widget example(bool enabled) => MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Center(
            child: NexioButton(
              'Apply',
              onPressed: enabled ? () {} : null,
              surfaceBuilder: (_, fill, spot, child) {
                light = spot;
                return ColoredBox(key: face, color: fill, child: child);
              },
            ),
          ),
        ),
      );
      for (final enabled in [true, false]) {
        await t.pumpWidget(example(enabled));
        final action = find.byKey(face);
        final bounds = t.getRect(action);
        final down = await t.startGesture(bounds.center);
        await down.moveBy(const Offset(42, 5));
        await t.pump();
        expect(t.getRect(action), bounds);
        expect(light?.progress, enabled ? 1.0 : null);
        await down.cancel();
        await t.pump();
        expect(light, isNull);
      }
    },
  );

  testWidgets(
    'a custom button surface moves with its label and keeps the tap target',
    (t) async {
      const surface = Key('surface');
      const color = Color(0xff225588);
      var taps = 0;
      NexioButtonLight? light;
      Widget example(bool enabled) => MaterialApp(
        home: Center(
          child: SizedBox(
            width: 260,
            child: NexioButton(
              'Apply',
              onPressed: enabled ? () => taps++ : null,
              color: color,
              surfaceBuilder: (context, fill, spot, label) {
                light = spot;
                return ColoredBox(key: surface, color: fill, child: label);
              },
            ),
          ),
        ),
      );
      await t.pumpWidget(example(true));
      final face = find.byKey(surface);
      expect(t.widget<ColoredBox>(face).color, color);
      expect(t.getSize(face).width, 260);
      expect(t.getSize(face).height, greaterThanOrEqualTo(48));
      expect(t.getCenter(face), t.getCenter(find.text('Apply')));
      final down = await t.startGesture(
        t.getTopLeft(face) + const Offset(25, 25),
      );
      await t.pump();
      await t.pump(const Duration(milliseconds: 90));
      expect(
        t.getTopLeft(face).dx,
        lessThan(t.getTopLeft(find.byType(NexioButton)).dx),
      );
      expect(
        t.getCenter(face).dx,
        closeTo(t.getCenter(find.text('Apply')).dx, .01),
      );
      expect(light!.position.dx, closeTo(25 / 260, .01));
      expect(light!.progress, inInclusiveRange(.75, 1));
      await down.up();
      await t.pumpAndSettle();
      expect(taps, 1);
      expect(light, isNull);
      final drag = await t.startGesture(t.getCenter(face));
      await drag.moveBy(const Offset(90, 20));
      await t.pumpAndSettle();
      expect(light!.position.dx, closeTo(.5 + 90 / 260, .01));
      expect(
        t.getCenter(face).dx,
        greaterThan(t.getCenter(find.byType(NexioButton)).dx + 2),
      );
      final radius = light!.radius;
      await drag.cancel();
      await t.pump();
      await t.pump(const Duration(milliseconds: 120));
      expect(light!.radius, greaterThan(radius));
      await t.pumpAndSettle();
      expect(t.getRect(face), t.getRect(find.byType(NexioButton)));
      expect(light, isNull);
      expect(taps, 1);
      await t.pumpWidget(example(false));
      await t.tap(face, warnIfMissed: false);
      await t.pumpAndSettle();
      expect(taps, 1);
    },
  );

  testWidgets(
    'secondary actions can use body weight without changing dialog labels',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
              child: SizedBox(
                width: 170,
                child: Column(
                  children: [
                    const NexioButton(
                      'Import calendar',
                      primary: false,
                      flat: true,
                      fontWeight: FontWeight.normal,
                      onPressed: null,
                    ),
                    NexioButton('OK', flat: true, onPressed: () {}),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      final ordinary = t.widget<Text>(find.text('Import calendar')).style!;
      expect(ordinary.fontWeight, FontWeight.normal);
      expect(ordinary.color!.a, closeTo(.38, .005));
      expect(
        t.widget<Text>(find.text('OK')).style!.fontWeight,
        FontWeight.w500,
      );
      expect(t.getSize(find.byType(NexioButton).first).height, greaterThan(50));
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'settings entries reserve a full chevron without changing plain preference rows',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                NexioTile(
                  'Home',
                  leading: const SizedBox.square(dimension: 28),
                  onTap: () {},
                ),
                NexioTile('Settings', onTap: () {}),
              ],
            ),
          ),
        ),
      );
      final icons = find.byType(NexioIcon);
      final tiles = find.byType(NexioTile);
      expect(
        t.widget<NexioIcon>(icons.first).symbol,
        NexioSymbol.chevronForward,
      );
      expect(
        t.widget<NexioIcon>(icons.last).symbol,
        NexioSymbol.preferenceArrow,
      );
      expect(t.getRect(tiles.first).right - t.getCenter(icons.first).dx, 21.5);
      expect(t.getSize(icons.first), const Size.square(17));
      expect(t.getRect(tiles.last).right - t.getCenter(icons.last).dx, 21);
      expect(t.getSize(icons.last), const Size.square(16));
    },
  );

  testWidgets('plain preference values leave 8 dp before a mirrored arrow', (
    t,
  ) async {
    for (final direction in TextDirection.values) {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Directionality(
              textDirection: direction,
              child: NexioTile('开始上课日期', detail: '2026/12/21', onTap: () {}),
            ),
          ),
        ),
      );
      final arrow = find.byType(NexioIcon);
      final value = find.text('2026/12/21');
      final rect = t.getRect(value);
      final center = t.getCenter(arrow);
      final ltr = direction == TextDirection.ltr;
      expect(ltr ? center.dx - rect.right : rect.left - center.dx, 8 + 5);
      expect(t.widget<Text>(value).style?.fontSize, 14.5);
      expect(t.widget<Text>(value).style?.letterSpacing, 0);
      final icon = t.renderObject<RenderBox>(arrow);
      final start = icon.localToGlobal(Offset.zero);
      expect(start.dx < center.dx, ltr);
    }
  });

  testWidgets('search aligns input and label and respects large text', (
    t,
  ) async {
    for (final scale in [1.0, 1.6]) {
      await t.pumpWidget(
        MaterialApp(
          theme: nexioTheme(),
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: const SizedBox(
                width: 320,
                child: NexioSearch(hint: '搜索设置项'),
              ),
            ),
          ),
        ),
      );
      final box = t.getRect(find.byType(NexioSearch));
      expect(box.height, scale == 1 ? equals(45) : greaterThan(45));
      expect(t.getTopLeft(find.text('搜索设置项')).dx - box.left, 44);
      expect(t.getTopLeft(find.byType(EditableText)).dx - box.left, 44);
      final field = t.widget<TextField>(find.byType(TextField));
      expect(field.style!.fontWeight, FontWeight.w500);
      expect(field.style!.fontSize, 17);
      expect(field.decoration!.hintStyle!.fontSize, 16);
      expect(field.decoration!.hintStyle!.color, const Color(0xffa2a2a2));
      expect(field.decoration!.fillColor, const Color(0xffe8e8e8));
    }
  });

  testWidgets('preferences use separate summary and action colors', (t) async {
    final custom = ColorScheme.fromSeed(seedColor: Colors.deepPurple);
    for (final (theme, summary, action) in [
      (nexioTheme(), const Color(0x99000000), const Color(0x66000000)),
      (
        nexioTheme(brightness: Brightness.dark),
        const Color(0x80ffffff),
        const Color(0x66ffffff),
      ),
      (
        nexioTheme(colorScheme: custom),
        custom.onSurfaceVariant,
        custom.onSurfaceVariant,
      ),
    ]) {
      await t.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: NexioTile(
              'Calendar',
              subtitle: 'Information',
              detail: 'Week',
              onTap: () {},
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.widget<Text>(find.text('Information')).style!.color, summary);
      expect(t.widget<Text>(find.text('Week')).style!.color, action);
      expect(t.widget<NexioIcon>(find.byType(NexioIcon)).color, action);
    }
  });

  testWidgets(
    'wrapped preference summaries retain 16 dp of breathing room and a centered arrow',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 320,
                child: NexioTile(
                  'Rule',
                  subtitle: 'First\nSecond\nThird',
                  onTap: () {},
                ),
              ),
            ),
          ),
        ),
      );
      final bounds = t.getRect(find.byType(NexioTile));
      expect(t.getTopLeft(find.text('Rule')).dy - bounds.top, closeTo(16, .1));
      expect(
        bounds.bottom - t.getBottomLeft(find.textContaining('Third')).dy,
        closeTo(16, .1),
      );
      expect(t.getCenter(find.byType(NexioIcon)).dx, closeTo(299, .1));
    },
  );
  test(
    'default surface, error and divider colors match the two Nexio palettes',
    () {
      final light = nexioTheme(),
          dark = nexioTheme(brightness: Brightness.dark);
      expect(light.scaffoldBackgroundColor, const Color(0xfff4f4f4));
      expect(light.colorScheme.error, const Color(0xffe94634));
      expect(light.dividerTheme.color!.a, closeTo(.06, .001));
      expect(dark.cardColor, const Color(0xff242424));
      expect(dark.colorScheme.primary, const Color(0xff277af7));
      expect(dark.colorScheme.error, const Color(0xfff12522));
      expect(
        nexioTheme(
          brightness: Brightness.dark,
          accent: Colors.teal,
        ).colorScheme.primary,
        Colors.teal,
      );
    },
  );
  testWidgets('status color applies only to the trailing detail', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: const NexioTile(
            'Access',
            detail: 'Allowed',
            detailColor: Colors.green,
          ),
        ),
      ),
    );
    expect(t.widget<Text>(find.text('Allowed')).style!.color, Colors.green);
    expect(
      t.widget<Text>(find.text('Access')).style!.color,
      isNot(Colors.green),
    );
  });

  for (final direction in TextDirection.values) {
    testWidgets('dates can use the space beside a short label $direction', (
      t,
    ) async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Directionality(
              textDirection: direction,
              child: SizedBox(
                width: 328,
                child: NexioTile('Start', detail: '2026/12/21', onTap: () {}),
              ),
            ),
          ),
        ),
      );
      final value = t.getRect(find.text('2026/12/21'));
      expect(value.height, lessThan(25));
      expect(value.overlaps(t.getRect(find.text('Start'))), isFalse);
    });
    testWidgets(
      'a long value and its arrow leave room for the label $direction',
      (t) async {
        const value = 'Landscape, portrait and split screen';
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Directionality(
                textDirection: direction,
                child: SizedBox(
                  width: 328,
                  child: NexioTile('Display', detail: value, onTap: () {}),
                ),
              ),
            ),
          ),
        );
        final text = t.getRect(find.text(value));
        expect(text.width, closeTo((328 - 32 - 8) * .6 - 8 - 10, .01));
        expect(text.overlaps(t.getRect(find.text('Display'))), isFalse);
      },
    );
    testWidgets('a short value returns space to the subtitle $direction', (
      t,
    ) async {
      const subtitle = '123456789012345';
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Directionality(
              textDirection: direction,
              child: const SizedBox(
                width: 310,
                child: NexioTile(
                  'Home',
                  subtitle: subtitle,
                  detail: 'OK',
                  trailing: SizedBox(width: 20),
                ),
              ),
            ),
          ),
        ),
      );
      final text = t.getRect(find.text(subtitle));
      final value = t.getRect(find.text('OK'));
      expect(text.height, lessThan(25));
      expect(value.overlaps(text), isFalse);
      expect(value.center.dx < text.center.dx, direction == TextDirection.rtl);
    });
  }
  testWidgets(
    'a supplied color scheme controls the whole surface and primary actions',
    (tester) async {
      for (final brightness in Brightness.values) {
        final colors = ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          brightness: brightness,
        );
        final theme = nexioTheme(colorScheme: colors);
        expect(theme.brightness, brightness);
        expect(theme.scaffoldBackgroundColor, colors.surfaceContainerLow);
        expect(theme.cardColor, colors.surface);
        expect(theme.hintColor, colors.onSurfaceVariant);
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(body: NexioButton('OK', onPressed: () {})),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.widget<Text>(find.text('OK')).style!.color,
          colors.onPrimary,
        );
      }
    },
  );
  testWidgets(
    'flat dialog actions remain the same height and block disabled taps',
    (tester) async {
      var count = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                Expanded(
                  child: NexioButton(
                    'Cancel',
                    flat: true,
                    primary: false,
                    foregroundColor: Colors.blue,
                    onPressed: () => count++,
                  ),
                ),
                const Expanded(
                  child: NexioButton('Save', flat: true, onPressed: null),
                ),
              ],
            ),
          ),
        ),
      );
      for (final text in ['Save', 'Cancel']) {
        await tester.tap(find.text(text), warnIfMissed: false);
        await tester.pumpAndSettle();
      }
      expect(count, 1);
      expect(
        tester.widget<Text>(find.text('Cancel')).style!.color,
        Colors.blue.withValues(alpha: 1),
      );
      expect(tester.getSize(find.byType(NexioButton).first).height, 50);
      expect(tester.getSize(find.byType(NexioButton).last).height, 50);
    },
  );
  testWidgets(
    'a scaffold footer is bounded by its text and does not cover the body',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: const Text('body'),
            bottomNavigationBar: NexioButton('Save', onPressed: () {}),
          ),
        ),
      );
      expect(tester.getSize(find.byType(NexioButton)).height, 50);
      expect(tester.getSize(find.byType(NexioButton)).width, 800);
      expect(find.text('body').hitTestable(), findsOneWidget);
    },
  );
  testWidgets(
    'folder outlines keep their hole and share the same 24 unit bounds',
    (t) async {
      const middle = Offset(12, 14);
      const outside = Offset(0, 0);
      for (final full in [false, true, false]) {
        final icon = full ? NexioSymbol.folderFill : NexioSymbol.folder;
        const color = Color(0xff753ea0);
        await t.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: NexioIcon(icon, size: 24, color: color, label: icon.name),
            ),
          ),
        );
        expect(find.bySemanticsLabel(icon.name), findsOneWidget);
        expect(t.getSize(find.byType(NexioIcon)), const Size.square(24));
        expect(
          find.byType(CustomPaint),
          paints..path(
            color: color,
            includes: [if (full) middle],
            excludes: [outside, if (!full) middle],
          ),
        );
      }
    },
  );
  testWidgets('all native vector glyphs paint at both sizes', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Wrap(
          children: [
            for (final size in [18.0, 40.0])
              for (final icon in NexioSymbol.values)
                NexioIcon(icon, size: size),
          ],
        ),
      ),
    );
    expect(
      find.byType(NexioIcon),
      findsNWidgets(NexioSymbol.values.length * 2),
    );
  });
  for (final brightness in Brightness.values) {
    testWidgets('large labels, disabled and enabled rows $brightness', (
      tester,
    ) async {
      var calls = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: nexioTheme(brightness: brightness),
          home: Scaffold(
            body: SizedBox(
              width: 280,
              child: NexioCard(
                children: [
                  NexioTile(
                    'On',
                    detail: 'long description ' * 15,
                    onTap: () => calls++,
                  ),
                  NexioTile('Off', enabled: false, onTap: () => calls++),
                  NexioButton('Apply', onPressed: () => calls++),
                ],
              ),
            ),
          ),
        ),
      );
      for (final text in ['On', 'Off', 'Apply']) {
        await tester.tap(find.text(text), warnIfMissed: false);
      }
      await tester.pumpAndSettle();
      expect(calls, 2);
    });
  }
}
