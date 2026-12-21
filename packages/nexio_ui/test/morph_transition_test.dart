import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  testWidgets(
    'contained content fits both dimensions when a tall tile opens into a wide card',
    (t) async {
      const key = ValueKey('content');
      final a = AnimationController(vsync: t);
      addTearDown(a.dispose);
      await t.pumpWidget(
        Center(
          child: NexioMorphTransition(
            animation: a,
            anchor: const Rect.fromLTWH(100, 160, 80, 240),
            containColor: const Color(0xff344556),
            preEased: true,
            child: const SizedBox(key: key, width: 320, height: 120),
          ),
        ),
      );
      final child = find.byKey(key);
      for (final t0 in [0.0, .25, .5, .75, 1.0]) {
        a.value = t0;
        await t.pump();
        final box = t.renderObject<RenderBox>(child);
        final painted = Rect.fromPoints(
          box.localToGlobal(Offset.zero),
          box.localToGlobal(box.size.bottomRight(Offset.zero)),
        );
        expect(painted.width, lessThanOrEqualTo(80 + 240 * t0 + .01));
        expect(painted.height, lessThanOrEqualTo(240 - 120 * t0 + .01));
        expect(painted.width / painted.height, closeTo(320 / 120, .001));
      }
    },
  );
  const card = ValueKey('card');
  const rect = Rect.fromLTWH(620, 48, 40, 80);
  Widget scene(
    Animation<double> clock, {
    bool eased = false,
    VoidCallback? onTap,
    Rect? from = rect,
  }) => Directionality(
    textDirection: TextDirection.ltr,
    child: Padding(
      padding: const EdgeInsets.only(left: 320),
      child: Center(
        child: NexioMorphTransition(
          animation: clock,
          preEased: eased,
          anchor: from,
          child: GestureDetector(
            key: card,
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: const SizedBox(width: 320, height: 160),
          ),
        ),
      ),
    ),
  );
  testWidgets(
    'morph follows a global origin on an offset pane, covering without distortion',
    (t) async {
      final clock = AnimationController(vsync: t);
      addTearDown(clock.dispose);
      int taps = 0;
      await t.pumpWidget(scene(clock, onTap: () => taps++, eased: true));
      final box = t.renderObject<RenderBox>(find.byKey(card));
      Offset origin() => box.localToGlobal(box.size.center(Offset.zero));
      expect(origin(), rect.center);
      expect(box.size, const Size(320, 160));
      expect(box.localToGlobal(Offset.zero), const Offset(560, 48));
      await t.tapAt(rect.center);
      await t.tapAt(rect.center + const Offset(46, 0));
      expect(taps, 1);
      clock.value = .5;
      await t.pump();
      expect(origin(), const Offset(600, 194));
      clock.value = 1;
      await t.pump();
      expect(origin(), const Offset(560, 300));
      expect(box.localToGlobal(Offset.zero), const Offset(400, 220));
      await t.tapAt(origin());
      expect(taps, 2);
    },
  );
  testWidgets(
    'interrupted expansion reverses from the visible frame and detaches listeners',
    (t) async {
      final clock = AnimationController(
        vsync: t,
        duration: NexioMorphTransition.openDuration,
      );
      addTearDown(clock.dispose);
      await t.pumpWidget(scene(clock));
      clock.forward();
      await t.pump();
      await t.pump(const Duration(milliseconds: 128));
      Offset center() => t.getCenter(find.byKey(card));
      final before = center();
      expect(before.dy, inExclusiveRange(88, 300));
      clock.reverse();
      await t.pump();
      expect((center() - before).distance, lessThan(.5));
      await t.pumpAndSettle();
      expect(center(), rect.center);
      await t.pumpWidget(scene(const AlwaysStoppedAnimation(1)));
      clock.forward();
      await t.pumpAndSettle();
      expect(center(), const Offset(560, 300));
      await t.pumpWidget(const SizedBox.shrink());
      clock.value = .5;
      await t.pump();
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('nonfinite and absent sources fall back to local reveal', (
    t,
  ) async {
    for (final rect in [
      null,
      Rect.zero,
      const Rect.fromLTRB(5, double.nan, 90, 100),
    ]) {
      await t.pumpWidget(scene(const AlwaysStoppedAnimation(.2), from: rect));
      expect(t.getCenter(find.byKey(card)).isFinite, isTrue);
      expect(t.takeException(), isNull);
    }
  });
}
