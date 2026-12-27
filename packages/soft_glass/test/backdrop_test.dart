// Keep the same widgets on both supported Flutter SDKs.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soft_glass/soft_glass.dart';

class _Motion extends ValueNotifier<int> {
  _Motion() : super(0);
  bool get observed => hasListeners;
}

void main() {
  testWidgets(
    'a shared backdrop preserves children and isolates mismatched filters',
    (tester) async {
      final motion = _Motion();
      addTearDown(motion.dispose);
      Widget scene({
        bool enabled = true,
        bool loading = false,
        bool pyramid = false,
        int revision = 0,
        double width = 240,
      }) => MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: width,
              height: 220,
              child: GlassBackdrop(
                background: ColoredBox(
                  color: revision.isEven ? Colors.red : Colors.blue,
                ),
                motion: motion,
                blur: 6,
                usePyramid: pyramid,
                enabled: enabled,
                loading: loading,
                revision: revision,
                child: const Column(
                  children: [
                    SoftGlass(
                      key: ValueKey('shared'),
                      useSharedBackdrop: true,
                      blur: 6,
                      child: TextField(),
                    ),
                    SoftGlass(
                      key: ValueKey('live'),
                      blur: 6,
                      child: SizedBox.square(dimension: 30),
                    ),
                    SoftGlass(
                      key: ValueKey('different'),
                      useSharedBackdrop: true,
                      blur: 7,
                      child: SizedBox.square(dimension: 30),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      bool hasLive(String key) => tester
          .widgetList<BackdropFilter>(
            find.descendant(
              of: find.byKey(ValueKey(key)),
              matching: find.byType(BackdropFilter),
            ),
          )
          .any((layer) => layer.enabled);
      Future<void> ready() async {
        for (int i = 0; i < 100 && hasLive('shared'); i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await tester.pump();
        }
        expect(hasLive('shared'), isFalse);
        expect(hasLive('live'), isTrue);
        expect(hasLive('different'), isTrue);
      }

      await tester.pumpWidget(scene(enabled: false));
      expect(hasLive('shared'), isTrue);
      await tester.enterText(find.byType(TextField), 'draft');
      await tester.pumpWidget(scene(loading: true));
      expect(hasLive('shared'), isFalse);
      expect(hasLive('different'), isFalse);
      expect(hasLive('live'), isTrue);
      expect(motion.observed, isFalse);
      expect(find.text('draft'), findsOneWidget);
      await tester.pumpWidget(scene());
      await ready();
      expect(motion.observed, isTrue);
      motion.value++;
      await tester.pump();
      await tester.pumpWidget(scene(revision: 1));
      await tester.pumpWidget(scene(revision: 2, width: 280, pyramid: true));
      await ready();
      expect(motion.observed, isTrue);
      await tester.pumpWidget(scene(revision: 3, pyramid: true));
      await tester.pumpWidget(scene(revision: 4));
      await ready();
      expect(find.text('draft'), findsOneWidget);
      await tester.pumpWidget(scene(enabled: false));
      expect(motion.observed, isFalse);
      expect(hasLive('shared'), isTrue);
      expect(find.text('draft'), findsOneWidget);
      await tester.pumpWidget(scene());
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();
      expect(motion.observed, isFalse);
      expect(tester.takeException(), isNull);
    },
  );
}
