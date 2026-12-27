import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  for (final short in [false, true]) {
    testWidgets(
      'an interrupted card lands at the same time (short return: $short)',
      (t) async {
        final key = GlobalKey<NavigatorState>();
        await t.pumpWidget(
          WidgetsApp(
            navigatorKey: key,
            color: const Color(0xff999999),
            onGenerateRoute: (_) => PageRouteBuilder<void>(
              pageBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        );
        const opening = Duration(milliseconds: 500);
        final route = PageRouteBuilder<void>(
          opaque: false,
          transitionDuration: opening,
          reverseTransitionDuration: short
              ? NexioCardMotion.returnDuration(opening)
              : opening,
          pageBuilder: (_, _, _) => const SizedBox.shrink(),
        );
        key.currentState!.push(route);
        final motion = NexioCardMotion(route);
        var finished = false;
        motion.completed.then((_) => finished = true);
        await t.pump();
        await t.pump(const Duration(milliseconds: 300));
        expect(motion.sourceOpacity.value, 0);
        key.currentState!.pop();
        await t.pump();
        expect(motion.overlayOpacity.value, 1);
        await t.pump(const Duration(milliseconds: 110));
        expect(motion.flight.value, closeTo(.38, .001));
        expect(motion.sourceOpacity.value, inExclusiveRange(0, 1));
        expect(finished, isFalse);
        await t.pump(const Duration(milliseconds: 30));
        expect(motion.sourceOpacity.value, 1);
        expect(motion.overlayOpacity.value, 0);
        await t.pump();
        expect(finished, short);
        await t.pumpAndSettle();
      },
    );
  }

  testWidgets('a modal keeps one mirrored page and releases it on removal', (
    t,
  ) async {
    final backdrop = NexioMorphBackdrop();
    const source = ValueKey('source');
    await t.pumpWidget(
      WidgetsApp(
        color: const Color(0xff999999),
        onGenerateRoute: (_) => PageRouteBuilder<void>(
          pageBuilder: (_, _, _) => backdrop.behind(
            Center(
              child: backdrop.source(
                const SizedBox.square(key: source, dimension: 42),
              ),
            ),
            dark: false,
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    final context = t.element(find.byKey(source));
    expect(NexioMorphBackdrop.maybeOf(context), same(backdrop));
    final navigator = Navigator.of(context);
    final snapshots = t
        .widget<SnapshotWidget>(find.byType(SnapshotWidget))
        .controller;
    PageRoute<void> open() {
      final route = PageRouteBuilder<void>(
        opaque: false,
        pageBuilder: (_, _, _) => const SizedBox.shrink(),
      );
      navigator.push(route);
      backdrop.followCard(NexioCardMotion(route));
      return route;
    }

    open();
    await t.pumpAndSettle();
    expect(snapshots.allowSnapshotting, isTrue);
    expect(
      t
          .widget<Opacity>(
            find
                .ancestor(
                  of: find.byKey(source),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity,
      1,
    );
    navigator.pop();
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    final second = open();
    await t.pumpAndSettle();
    expect(snapshots.allowSnapshotting, isTrue);
    navigator.removeRoute(second);
    await t.pumpAndSettle();
    expect(snapshots.allowSnapshotting, isFalse);
    await t.pumpWidget(const SizedBox.shrink());
    backdrop.dispose();
  });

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
