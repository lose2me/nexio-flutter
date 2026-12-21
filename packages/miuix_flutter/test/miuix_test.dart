// Keep the same Material types on Flutter OH 3.44 and newer Flutter SDKs.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miuix_flutter/miuix_flutter.dart';

void main() {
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
