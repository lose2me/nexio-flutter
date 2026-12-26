import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  testWidgets(
    'snapshot follows an interrupted button and releases behind a platform swipe',
    (t) async {
      final motion = AnimationController(
        vsync: t,
        duration: NexioMorphTransition.openDuration,
        reverseDuration: NexioMorphTransition.closeDuration,
      );
      final backdrop = NexioMorphBackdrop();
      final gesture = ValueNotifier(false);
      const button = ValueKey('button');
      final content = backdrop.behind(
        Center(
          child: backdrop.source(
            const ColoredBox(
              color: Color(0xff444444),
              child: SizedBox.square(key: button, dimension: 56),
            ),
          ),
        ),
        dark: false,
      );
      await t.pumpWidget(
        MediaQuery(data: const MediaQueryData(), child: content),
      );
      final source = backdrop.capture()!;
      final frame = t.getRect(find.byKey(button));
      const page = ValueKey('page');
      await t.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Stack(
              fit: StackFit.expand,
              children: [
                content,
                NexioMorphTransition(
                  animation: motion,
                  anchor: frame,
                  capsule: const Color(0xffaaaaaa),
                  sourceImage: source,
                  child: const ColoredBox(key: page, color: Color(0xff111111)),
                ),
              ],
            ),
          ),
        ),
      );
      bool cached() => t
          .widget<SnapshotWidget>(find.byType(SnapshotWidget))
          .controller
          .allowSnapshotting;
      expect(cached(), isFalse);
      motion.forward();
      backdrop.follow(motion, gesture: gesture);
      expect(cached(), isFalse);
      await t.pump();
      await t.pump(const Duration(milliseconds: 28));
      expect(cached(), isTrue);
      final opening = t.getRect(find.byKey(page));
      expect(opening.width, inExclusiveRange(56, 800));
      motion.reverse();
      await t.pump();
      expect(t.getRect(find.byKey(page)), opening);
      await t.pumpAndSettle();
      expect(cached(), isFalse);
      motion.forward();
      backdrop.follow(motion, gesture: gesture);
      await t.pumpAndSettle();
      expect(cached(), isFalse);
      gesture.value = true;
      motion.reverse();
      await t.pump();
      expect(cached(), isFalse);
      motion.forward();
      await t.pumpAndSettle();
      gesture.value = false;
      motion.reverse();
      await t.pump();
      expect(cached(), isTrue);
      await t.pumpAndSettle();
      expect(cached(), isFalse);
      await t.pumpWidget(const SizedBox.shrink());
      source.dispose();
      gesture.dispose();
      backdrop.dispose();
      motion.dispose();
    },
  );
}
