part of 'nexio_ui.dart';

/// NexioUI's two layers share one progress value. A gesture can supply
/// its own fraction, then settle from there with the same controller.
class NexioPageSlide extends AnimatedWidget {
  const NexioPageSlide({
    super.key,
    required Animation<double> progress,
    required this.child,
    this.corners = defaultCorners,
  }) : behind = false,
       super(listenable: progress);

  const NexioPageSlide.behind({
    super.key,
    required Animation<double> progress,
    required this.child,
  }) : corners = BorderRadius.zero,
       behind = true,
       super(listenable: progress);

  static const defaultCorners = BorderRadius.all(Radius.circular(20));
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
    final motion = reduced ? null : flight(progress.value, open: open);
    if (motion == null) {
      return open
          ? progress.animateTo(1, duration: Duration.zero)
          : progress.animateBack(0, duration: Duration.zero);
    }
    return open
        ? progress.animateWith(motion)
        : progress.animateBackWith(motion);
  }

  /// The same flight drives a Navigator route and a retained detail panel.
  /// Use with TransitionRoute.createSimulation so the outgoing page follows
  /// the incoming page's actual progress, including a mid-flight reversal.
  static Simulation? flight(double value, {required bool open}) {
    final from = open ? value : 1 - value;
    if (from == 1) return null;
    final curve = open ? enterCurve : exitCurve;
    final duration = open ? enterDuration : exitDuration;
    var start = 0.0;
    if (from > 0) {
      var low = 0.0, high = 1.0;
      for (var i = 0; i < 18; i++) {
        final mid = (low + high) / 2;
        if (curve.transform(mid) < from) {
          low = mid;
        } else {
          high = mid;
        }
      }
      start = (low + high) / 2;
    }
    final ms = (duration.inMilliseconds * (1 - start)).floor();
    return _PageFlight(
      curve,
      open,
      value,
      start,
      math.max(open ? 200 : 100, ms) / 1000,
    );
  }

  final BorderRadius corners;
  final bool behind;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = (listenable as Animation<double>).value;
    final sign = Directionality.of(context) == TextDirection.ltr ? 1 : -1;
    final slide = FractionalTranslation(
      translation: Offset(sign * (behind ? -.24 * p : 1 - p), 0),
      child: behind
          ? child
          : ClipRSuperellipse(
              borderRadius: corners,
              clipBehavior: p > 0 && p < 1 ? Clip.antiAlias : Clip.none,
              child: child,
            ),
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

class _PageFlight extends Simulation {
  _PageFlight(this.curve, this.open, this.initial, this.start, this.seconds);

  final Curve curve;
  final bool open;
  final double initial, start, seconds;

  @override
  double x(double time) {
    if (time <= 0) return initial;
    if (time >= seconds) return open ? 1 : 0;
    final p = curve.transform(start + (1 - start) * time / seconds);
    return open ? math.max(initial, p) : math.min(initial, 1 - p);
  }

  @override
  double dx(double time) {
    if (isDone(time)) return 0;
    final h = tolerance.time;
    return (x(time + h) - x(time - h)) / (2 * h);
  }

  @override
  bool isDone(double time) => time >= seconds;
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
