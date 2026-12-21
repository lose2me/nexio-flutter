// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  late Color selected;
  final palette = find.byType(NexioColorPalette);
  Future<void> show(
    WidgetTester t, {
    bool rtl = false,
    double width = 260,
    bool preview = true,
  }) async {
    selected = const Color(0x803385e9);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: width,
              height: 260,
              child: ListView(
                children: [
                  Directionality(
                    textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                    child: StatefulBuilder(
                      builder: (c, refresh) => NexioColorPalette(
                        color: selected,
                        showPreview: preview,
                        onChanged: (v) => refresh(() => selected = v),
                      ),
                    ),
                  ),
                  const SizedBox(height: 800),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'a press selects now and a drag through shades wins over the list',
    (t) async {
      await show(t);
      final start = t.getTopLeft(palette) + const Offset(10, 50);
      final finger = await t.startGesture(start);
      expect(selected.toARGB32(), 0x80ffe6e6);
      await t.pump();
      await finger.moveBy(const Offset(11, 0));
      await t.pump();
      expect(selected.toARGB32(), 0x80fff2e6);
      await finger.moveTo(start + const Offset(120, 78));
      await t.pump();
      expect(selected.toARGB32(), 0x8000d9d9);
      await finger.moveTo(start + const Offset(375, 250));
      await finger.up();
      await t.pump();
      expect(selected.toARGB32(), 0x80000000);
      expect(t.getTopLeft(palette) + const Offset(10, 50), start);
    },
  );

  for (final rtl in [false, true]) {
    testWidgets('gray, alpha, preview and semantics (rtl = $rtl)', (t) async {
      await show(t, rtl: rtl, width: 242.5, preview: false);
      expect(t.getSize(palette).height, 218);
      final bounds = t.getRect(palette);
      Offset point(double x, double y) =>
          bounds.topLeft + Offset(rtl ? bounds.width - x : x, y);
      await t.tapAt(point(1, 205));
      await t.pump();
      expect(selected.toARGB32(), 0x003385e9);
      await t.tapAt(point(bounds.width - 1, 205));
      await t.pump();
      expect(selected.toARGB32(), 0xff3385e9);
      expect(t.getSemantics(find.bySemanticsLabel('Opacity')).value, '100%');
      await t.tapAt(point(bounds.width - 10, 13));
      await t.pump();
      expect(selected.toARGB32(), 0xffffffff);
      await t.tapAt(point(bounds.width / 2, 205));
      await t.pump();
      expect(selected.a, closeTo(.5, .001));
      expect(t.getSemantics(find.bySemanticsLabel('Color')).value, '#FFFFFF');
      await t.tapAt(point(10, 160));
      await t.pump();
      expect(selected.toARGB32() & 0xffffff, 0x330000);
      expect(selected.a, closeTo(.5, .001));
    });
  }
}
