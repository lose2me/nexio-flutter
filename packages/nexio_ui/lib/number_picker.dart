part of 'nexio_ui.dart';

/// Value and scroll position for a single [NexioNumberPicker].
///
/// Read [value] when confirming a choice. This reads the row nearest the
/// centre even during a fling, before the selected-item notification arrives.
class NexioPickerController extends FixedExtentScrollController {
  NexioPickerController({
    this.min = 0,
    required this.max,
    int? initial,
    this.wrap = false,
  }) : assert(max >= min),
       super(
         initialItem: (initial ?? min).clamp(min, max) - min,
         keepScrollOffset: false,
       );

  final int min, max;
  final bool wrap;
  int get length => max - min + 1;
  int get index => hasClients ? selectedItem : initialItem;
  int get value => at(index);
  int at(int row) => min + (wrap ? row % length : row.clamp(0, length - 1));

  void jumpToValue(int target) {
    final item = target.clamp(min, max) - min;
    if (!wrap) {
      jumpToItem(item);
      return;
    }
    final cycle = (index / length).floor();
    jumpToItem(cycle * length + item);
  }

  bool _canMove(int delta) =>
      length > 1 && (wrap || (value + delta >= min && value + delta <= max));

  void _move(int delta, {required bool reduce}) {
    if (!_canMove(delta)) return;
    if (reduce) {
      jumpToItem(index + delta);
    } else {
      animateToItem(
        index + delta,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
      );
    }
  }
}

/// A finite or looping number wheel. Horizontal wheels divide the available
/// width into [visibleItems] cells while [itemHeight] sets the row height.
class NexioNumberPicker extends StatefulWidget {
  const NexioNumberPicker({
    super.key,
    required this.controller,
    this.format,
    this.onChanged,
    this.label,
    this.textStyle,
    this.itemHeight = 60,
    this.visibleItems = 3,
    this.axis = Axis.vertical,
    this.haptics = true,
    this.enabled = true,
  }) : assert(itemHeight > 0 && visibleItems > 0 && visibleItems % 2 == 1);
  final NexioPickerController controller;
  final String Function(int)? format;
  final ValueChanged<int>? onChanged;
  final String? label;
  final TextStyle? textStyle;
  final double itemHeight;
  final int visibleItems;
  final Axis axis;
  final bool haptics, enabled;
  @override
  State<NexioNumberPicker> createState() => _NumberPickerState();
}

class _NumberPickerState extends State<NexioNumberPicker> {
  bool focused = false;
  double _extent = 0;

  String text(int number) => widget.format?.call(number) ?? '$number';
  @override
  Widget build(BuildContext context) {
    final wheel = widget.controller;
    final font =
        widget.textStyle ??
        TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.onSurface,
        );
    final reduce = MediaQuery.disableAnimationsOf(context);
    bool canMove(int delta) => widget.enabled && wheel._canMove(delta);
    void move(int delta) {
      if (widget.enabled) wheel._move(delta, reduce: reduce);
    }

    final horizontal = widget.axis == Axis.horizontal;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final turn = horizontal ? (rtl ? 1 : -1) : 0;
    Widget orient(int turns, Widget child) =>
        turns == 0 ? child : RotatedBox(quarterTurns: turns, child: child);
    Widget list(double extent) => orient(
      turn,
      ListWheelScrollView.useDelegate(
        controller: wheel,
        itemExtent: extent,
        physics: widget.enabled
            ? _PickerPhysics(this)
            : const NeverScrollableScrollPhysics(),
        // A nearly flat viewport keeps the labels on their row centres.
        // Scale and fade the entire glyph as it moves through the wheel.
        diameterRatio: 100,
        onSelectedItemChanged: (i) {
          if (!widget.enabled) return;
          if (widget.haptics) HapticFeedback.selectionClick();
          setState(() {});
          widget.onChanged?.call(wheel.at(i));
        },
        childDelegate: ListWheelChildBuilderDelegate(
          childCount: wheel.wrap && wheel.length > 1 ? null : wheel.length,
          builder: (context, index) => AnimatedBuilder(
            animation: wheel,
            child: orient(
              -turn,
              Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(text(wheel.at(index)), style: font, maxLines: 1),
                ),
              ),
            ),
            builder: (context, child) {
              final distance = (index - wheel.offset / extent).abs();
              final t = math.min(1.0, 2 * distance / widget.visibleItems);
              final scale = 1 - .2 * t;
              return Transform.scale(
                scale: scale,
                child: Opacity(
                  opacity: (1 - t) * (1 - .5 * t) * scale,
                  child: child,
                ),
              );
            },
          ),
        ),
      ),
    );

    return CallbackShortcuts(
      bindings: {
        if (horizontal) ...{
          const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
              move(rtl ? -1 : 1),
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
              move(rtl ? 1 : -1),
        } else ...{
          const SingleActivator(LogicalKeyboardKey.arrowDown): () => move(1),
          const SingleActivator(LogicalKeyboardKey.arrowUp): () => move(-1),
        },
      },
      child: FocusableActionDetector(
        enabled: widget.enabled,
        onShowFocusHighlight: (value) => setState(() => focused = value),
        child: Semantics(
          enabled: widget.enabled,
          label: widget.label,
          value: text(wheel.value),
          increasedValue: canMove(1) ? text(wheel.at(wheel.index + 1)) : null,
          decreasedValue: canMove(-1) ? text(wheel.at(wheel.index - 1)) : null,
          onIncrease: canMove(1) ? () => move(1) : null,
          onDecrease: canMove(-1) ? () => move(-1) : null,
          excludeSemantics: true,
          child: Opacity(
            opacity: widget.enabled ? 1 : .26,
            child: SizedBox(
              height: horizontal
                  ? widget.itemHeight
                  : widget.itemHeight * widget.visibleItems,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: focused
                      ? Border.all(
                          width: 2,
                          color: Theme.of(context).colorScheme.primary,
                        )
                      : null,
                ),
                child: LayoutBuilder(
                  builder: (context, box) {
                    final width = box.hasBoundedWidth && box.maxWidth > 0
                        ? box.maxWidth
                        : widget.itemHeight * widget.visibleItems;
                    final extent = horizontal
                        ? width / widget.visibleItems
                        : widget.itemHeight;
                    // FixedExtentScrollController keeps pixels on resize. Correct
                    // the row coordinate during layout, before the first paint.
                    if (_extent > 0 && _extent != extent && wheel.hasClients) {
                      wheel.position.correctPixels(
                        wheel.offset * extent / _extent,
                      );
                    }
                    _extent = extent;
                    return horizontal
                        ? SizedBox(width: width, child: list(extent))
                        : list(extent);
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Match the Android picker in row units, so a fling across a 44 dp row
/// and one across a 60 dp row coast the same number of items.
class _PickerPhysics extends ClampingScrollPhysics {
  const _PickerPhysics(this._picker, {super.parent});

  final _NumberPickerState _picker;
  static const _decay = 4.2;
  static final _snap = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 200,
    ratio: .78,
  );

  @override
  _PickerPhysics applyTo(ScrollPhysics? ancestor) =>
      _PickerPhysics(_picker, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final tolerance = toleranceFor(position);
    final start = position.pixels;
    final extent = _picker._extent;
    final cutoff = 3.4 * extent;
    final travel = math.max(0.0, velocity.abs() - cutoff) / _decay;
    final raw = start + velocity.sign * travel;
    final target = ((raw / extent).round() * extent).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (velocity.abs() < tolerance.velocity &&
        (target - start).abs() < tolerance.distance) {
      return null;
    }
    // Leave the last tenth of a row to the spring. Coasting past the
    // selected centre makes the next number light up, then roll back.
    final room = (target - start) * velocity.sign - .1 * extent;
    final speed = math.min(
      velocity.abs(),
      cutoff + _decay * math.max(0.0, room),
    );
    ScrollSpringSimulation snap(double at, double velocity) =>
        ScrollSpringSimulation(
          _snap,
          at,
          target,
          velocity,
          tolerance: tolerance,
        );

    if (speed <= cutoff) return snap(start, velocity.sign * speed);
    final coast = FrictionSimulation(
      math.exp(-_decay),
      start,
      velocity.sign * speed,
    );
    final duration = math.log(speed / cutoff) / _decay;
    return _PickerFling(
      coast,
      duration,
      snap(coast.x(duration), coast.dx(duration)),
    );
  }
}

class _PickerFling extends Simulation {
  _PickerFling(this.coast, this.duration, this.snap);

  final FrictionSimulation coast;
  final double duration;
  final ScrollSpringSimulation snap;

  @override
  double x(double time) =>
      time < duration ? coast.x(time) : snap.x(time - duration);

  @override
  double dx(double time) =>
      time < duration ? coast.dx(time) : snap.dx(time - duration);

  @override
  bool isDone(double time) => time >= duration && snap.isDone(time - duration);
}
