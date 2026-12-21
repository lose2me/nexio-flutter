// Keep the same Material types on Flutter OH 3.44 and newer Flutter SDKs.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soft_glass/soft_glass.dart';

void main() {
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
        tester.widget<BackdropFilter>(find.byType(BackdropFilter)).enabled,
        material != GlassMaterial.solid,
      );
    });
  }
}
