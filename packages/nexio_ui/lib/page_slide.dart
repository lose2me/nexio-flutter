part of 'nexio_ui.dart';

/// NexioUI's two layers share one progress value. A gesture can supply
/// its own fraction, then settle from there with the same controller.
class NexioPageSlide extends AnimatedWidget {
  const NexioPageSlide({
    super.key,
    required Animation<double> progress,
    required this.child,
  }) : behind = false,
       super(listenable: progress);

  const NexioPageSlide.behind({
    super.key,
    required Animation<double> progress,
    required this.child,
  }) : behind = true,
       super(listenable: progress);

  static const enterDuration = Duration(milliseconds: 600);
  static const exitDuration = Duration(milliseconds: 320);
  static const Curve enterCurve = _PageEnterCurve();
  static const Curve exitCurve = Cubic(.36, .18, .3, .85);

  /// Continue along the remaining segment of the Android curve after a drag
  /// or a change of direction. A normal push/pop uses the entire curve.
  static TickerFuture settle(
    AnimationController progress, {
    required bool open,
    bool reduced = false,
  }) {
    final from = open ? progress.value : 1 - progress.value;
    Curve curve = open ? enterCurve : exitCurve;
    var duration = open ? enterDuration : exitDuration;
    if (reduced || from == 1) {
      duration = Duration.zero;
    } else if (from > 0) {
      var low = 0.0, high = 1.0;
      for (var i = 0; i < 18; i++) {
        final mid = (low + high) / 2;
        if (curve.transform(mid) < from) {
          low = mid;
        } else {
          high = mid;
        }
      }
      final start = (low + high) / 2;
      final ms = (duration.inMilliseconds * (1 - start)).floor();
      duration = Duration(milliseconds: math.max(open ? 200 : 100, ms));
      curve = _SlideTail(curve, start, from);
    }
    return open
        ? progress.animateTo(1, curve: curve, duration: duration)
        : progress.animateBack(0, curve: curve, duration: duration);
  }

  final bool behind;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = (listenable as Animation<double>).value;
    final sign = Directionality.of(context) == TextDirection.ltr ? 1 : -1;
    final slide = FractionalTranslation(
      translation: Offset(sign * (behind ? -.24 * p : 1 - p), 0),
      child: child,
    );
    if (!behind) return slide;
    return Offstage(
      offstage: p == 1,
      child: Stack(
        fit: StackFit.expand,
        children: [
          slide,
          if (p > 0 && p < 1)
            IgnorePointer(
              child: ColoredBox(color: Colors.black.withValues(alpha: .42 * p)),
            ),
        ],
      ),
    );
  }
}

class _SlideTail extends Curve {
  const _SlideTail(this.curve, this.start, this.from);
  final Curve curve;
  final double start, from;

  @override
  double transformInternal(double t) {
    final global = curve.transform(start + t * (1 - start));
    return ((global - from) / (1 - from)).clamp(0.0, 1.0);
  }
}

/// From NexioUI's OobeQuartOutSoftStartEasing. Match both slope and
/// position at the point where the soft start joins the power curve.
class _PageEnterCurve extends Curve {
  const _PageEnterCurve();

  @override
  double transformInternal(double t) {
    const k = .48;
    final x = t < k ? t * t / k * (2 - t / k) : t;
    return 1 - math.pow(1 - x, 4.5).toDouble();
  }
}
