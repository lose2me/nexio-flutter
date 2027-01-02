import 'dart:math' as math;
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:flutter/widgets.dart';

/// The rail, its buttons and the page margins follow the same spring clock.
/// The panel finishes changing shape before it reaches the top of the page.
class NexioTabletFrame {
  const NexioTabletFrame._(
    this.expansion,
    this.slide,
    this.lift,
    this._items,
    this.landing,
  );

  final double expansion;
  final double slide;

  /// Independent vertical travel of the top edge, clamped to the safe area.
  final double lift;
  final double landing;
  final List<double> _items;

  static const _settleAt = .8;
  double get shape => (slide / _settleAt).clamp(0.0, 1.0);
  double item(int index) => (_items[index] / _settleAt).clamp(0.0, 1.0);
}

/// Moves a navigation panel between icon rail, sidebar and top capsule.
/// Only listeners of the supplied frame update on a tick. The page can keep
/// its final constraints and translate without remeasuring its contents.
class NexioTabletMotion extends StatefulWidget {
  const NexioTabletMotion({
    super.key,
    required this.expanded,
    required this.docked,
    required this.itemCount,
    required this.builder,
    this.enabled = true,
  });

  final bool expanded;
  final bool docked;
  final bool enabled;
  final int itemCount;
  final Widget Function(BuildContext, ValueListenable<NexioTabletFrame>)
  builder;

  @override
  State<NexioTabletMotion> createState() => _NexioTabletMotionState();
}

class _NexioTabletMotionState extends State<NexioTabletMotion>
    with SingleTickerProviderStateMixin {
  Ticker? _ticker;
  late final ValueNotifier<NexioTabletFrame> _frame = ValueNotifier(_target);
  bool _reduced = false;
  double _time = 0;
  double _residual = 0;
  // The rail width, horizontal and vertical travel, then the button slides.
  List<_Track> _tracks = const [];
  bool _returning = false;

  double get _width => widget.expanded ? 1 : 0;
  double get _top => widget.docked ? 1 : 0;
  NexioTabletFrame get _target => NexioTabletFrame._(
    _width,
    _top,
    _top,
    List.filled(widget.itemCount, _top),
    0,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced && _ticker?.isActive == true) _finish();
  }

  @override
  void didUpdateWidget(NexioTabletMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled != oldWidget.enabled ||
        widget.itemCount != oldWidget.itemCount) {
      _finish();
      return;
    }
    if (widget.expanded == oldWidget.expanded &&
        widget.docked == oldWidget.docked)
      return;
    if (_reduced || !widget.enabled) {
      _finish();
      return;
    }
    final current = _frame.value;
    _returning = !widget.docked && oldWidget.docked;
    _residual = current.landing;
    final dock = widget.docked ? _toTop : _toSide;
    // Sample the interrupted path before starting a reverse. A button that
    // hasn't reached its stagger delay should stay where the user saw it.
    double velocity(int index) =>
        _tracks.isEmpty ? 0 : _tracks[index].velocity(_time);
    _tracks = [
      _Track(_rail, current.expansion, _width, velocity(0)),
      _Track(dock, current.slide, _top, velocity(1)),
      _Track(
        widget.docked ? _lift : _drop,
        current.lift,
        _top,
        velocity(2),
        tolerance: _edgeTolerance,
      ),
      for (var i = 0; i < widget.itemCount; i++)
        _Track(
          dock,
          current._items[i],
          _top,
          velocity(3 + i),
          delay: .02 * (widget.docked ? widget.itemCount - 1 - i : i),
        ),
    ];
    _time = 0;
    (_ticker ??= createTicker(_tick))
      ..stop()
      ..start();
  }

  static SpringDescription _spring(double ratio, double seconds) =>
      SpringDescription.withDampingRatio(
        mass: 1,
        stiffness: math.pow(2 * math.pi / seconds, 2).toDouble(),
        ratio: ratio,
      );
  static final _toTop = _spring(.82, .45);
  static final _toSide = _spring(.97, .26);
  static final _lift = _spring(.97, .23);
  static final _drop = _spring(.72, .5);
  static final _rail = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 400,
  );
  // The edge offsets are only 2 and 8 dp. Their final 0.5% is under
  // 0.04 dp and should never outlast the visible return.
  static const _edgeTolerance = Tolerance(distance: .005, velocity: .12);
  static final _bounce = SpringSimulation(
    SpringDescription.withDampingRatio(mass: 1, stiffness: 400, ratio: .85),
    1,
    0,
    0,
    tolerance: _edgeTolerance,
  );

  bool _settled() {
    for (var i = 0; i < _tracks.length; i++) {
      final track = _tracks[i];
      if (track.done(_time)) continue;
      // A tab at the capsule end is already stationary on screen. Don't
      // keep the ticker alive for its invisible staggered spring tail.
      if (i >= 3 &&
          widget.docked &&
          track.value(_time) >= NexioTabletFrame._settleAt)
        continue;
      return false;
    }
    return true;
  }

  void _tick(Duration elapsed) {
    _time = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    final bounceTime = _time - .42;
    if ((!_returning || bounceTime >= 0 && _bounce.isDone(bounceTime)) &&
        _settled()) {
      _finish();
      return;
    }
    final landing = !_returning
        ? 0.0
        : bounceTime >= 0
        ? _bounce.x(bounceTime)
        : const Cubic(
            0,
            0,
            .2,
            1,
          ).transform((1 + bounceTime / .2).clamp(0.0, 1.0));
    _frame.value = NexioTabletFrame._(
      _tracks[0].value(_time).clamp(0.0, 1.0),
      math.max(0, _tracks[1].value(_time)),
      _tracks[2].value(_time).clamp(0.0, 1.0),
      List.generate(
        widget.itemCount,
        (i) => _tracks[3 + i].value(_time),
        growable: false,
      ),
      // Reverse from the bottom edge the user saw, even at peak bounce.
      _residual == 0 ? landing : landing + _residual * _bounce.x(_time),
    );
  }

  void _finish() {
    _ticker?.stop();
    _tracks = const [];
    _frame.value = _target;
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _frame);

  @override
  void dispose() {
    _ticker?.dispose();
    _frame.dispose();
    super.dispose();
  }
}

class _Track {
  _Track(
    SpringDescription spring,
    double from,
    double to,
    double velocity, {
    this.delay = 0,
    Tolerance tolerance = const Tolerance(distance: .001, velocity: .05),
  }) : _motion = SpringSimulation(
         spring,
         from,
         to,
         velocity,
         tolerance: tolerance,
       );
  final SpringSimulation _motion;
  final double delay;
  double value(double time) => _motion.x(math.max(0, time - delay));
  double velocity(double time) => time < delay ? 0 : _motion.dx(time - delay);
  bool done(double time) => time >= delay && _motion.isDone(time - delay);
}
