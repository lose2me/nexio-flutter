import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

ui.Image _card() {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(
    const Rect.fromLTWH(0, 0, 120, 120),
    Paint()..color = const Color(0xff22aa33),
  );
  final picture = recorder.endRecording();
  final image = picture.toImageSync(120, 120);
  picture.dispose();
  return image;
}

void main() {
  testWidgets(
    'a flip captures the page once, unlocks the result and can reverse mid-flight',
    (t) async {
      final image = _card();
      final motion = AnimationController(
        vsync: t,
        duration: NexioFlipTransition.openDuration,
        reverseDuration: NexioFlipTransition.closeDuration,
      );
      addTearDown(motion.dispose);
      addTearDown(image.dispose);
      var taps = 0;
      final builds = ValueNotifier(0);
      addTearDown(builds.dispose);
      await t.pumpWidget(
        NexioFlipTransition(
          animation: motion..forward(),
          anchor: const Rect.fromLTWH(80, 90, 120, 120),
          front: image,
          child: Builder(
            builder: (c) {
              builds.value++;
              return GestureDetector(
                onTap: () => taps++,
                child: const ColoredBox(color: Color(0xff0044dd)),
              );
            },
          ),
        ),
      );
      final snapshots = t
          .widget<SnapshotWidget>(find.byType(SnapshotWidget))
          .controller;
      expect(snapshots.allowSnapshotting, isTrue);
      for (final delay in [40, 60, 120, 150, 300]) {
        await t.pump(Duration(milliseconds: delay));
      }
      expect(builds.value, 1);
      await t.tapAt(const Offset(70, 70));
      expect(taps, 0);
      await t.pump(const Duration(milliseconds: 60));
      expect(snapshots.allowSnapshotting, isFalse);
      await t.tapAt(const Offset(70, 70));
      expect(taps, 1);
      motion.reverse();
      await t.pump();
      await t.pump(const Duration(milliseconds: 200));
      expect(snapshots.allowSnapshotting, isTrue);
      await t.pumpAndSettle();
      expect(motion.isDismissed, isTrue);
      motion.forward();
      await t.pump();
      await t.pump(const Duration(milliseconds: 90));
      motion.reverse();
      await t.pumpAndSettle();
      expect(snapshots.allowSnapshotting, isFalse);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'replacing the route animation and resizing leave no dangling image listeners',
    (t) async {
      final image = _card();
      final motion = AnimationController(
        vsync: t,
        duration: NexioFlipTransition.openDuration,
      );
      addTearDown(motion.dispose);
      addTearDown(image.dispose);
      addTearDown(t.view.reset);
      Widget view(Animation<double> a) => NexioFlipTransition(
        animation: a,
        anchor: const Rect.fromLTWH(96, 55, 180, 180),
        front: image,
        child: const ColoredBox(color: Color(0xff0044dd)),
      );
      await t.pumpWidget(view(motion..forward()));
      await t.pump(const Duration(milliseconds: 195));
      t.view.physicalSize = const Size(1100, 1570);
      await t.pump();
      await t.pumpWidget(view(kAlwaysCompleteAnimation));
      expect(
        t
            .widget<SnapshotWidget>(find.byType(SnapshotWidget))
            .controller
            .allowSnapshotting,
        isFalse,
      );
      await t.pumpWidget(const SizedBox());
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    },
  );
}
