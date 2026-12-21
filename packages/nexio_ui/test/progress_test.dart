// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  final bar = find.byType(NexioProgressBar);
  Widget app(
    double? value, {
    bool reduce = false,
    bool dark = false,
    bool rtl = false,
  }) => MaterialApp(
    theme: nexioTheme(brightness: dark ? Brightness.dark : Brightness.light),
    home: Scaffold(
      body: Center(
        child: MediaQuery(
          data: MediaQueryData(disableAnimations: reduce),
          child: Directionality(
            textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
            child: SizedBox(
              width: 240,
              child: NexioProgressBar(progress: value),
            ),
          ),
        ),
      ),
    ),
  );
  testWidgets('hairline expands and contracts without an idle ticker', (
    t,
  ) async {
    await t.pumpWidget(app(null));
    expect(t.getSize(bar), const Size(240, .5));
    await t.pumpWidget(app(.25));
    await t.pump(const Duration(milliseconds: 120));
    expect(t.getSize(bar).height, inExclusiveRange(.5, 5));
    await t.pump(const Duration(milliseconds: 220));
    expect(t.getSize(bar).height, closeTo(5, .001));
    await t.pumpWidget(app(.7));
    await t.pumpAndSettle();
    expect(t.getSemantics(bar).value, '70%');
    expect(t.binding.hasScheduledFrame, isFalse);
    await t.pumpWidget(app(null));
    await t.pump(const Duration(milliseconds: 100));
    final h = t.getSize(bar).height;
    expect(h, inExclusiveRange(.5, 5));
    await t.pumpWidget(app(.5));
    expect(t.getSize(bar).height, closeTo(h, .01));
    await t.pumpAndSettle();
    await t.pumpWidget(app(null));
    await t.pump(const Duration(milliseconds: 240));
    expect(t.getSize(bar).height, closeTo(.5, .001));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  testWidgets('reduced motion sets final geometry on the first frame', (
    t,
  ) async {
    await t.pumpWidget(app(0, reduce: true, dark: true, rtl: true));
    expect(t.getSize(bar), const Size(240, 5));
    await t.pumpWidget(app(1, reduce: true, dark: true, rtl: true));
    expect(t.getSemantics(bar).value, '100%');
    await t.pumpWidget(app(null, reduce: true, dark: true, rtl: true));
    expect(t.getSize(bar).height, closeTo(.5, .001));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}
