import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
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
