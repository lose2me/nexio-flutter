part of 'miuix_flutter.dart';

/// A capsule slider. The white thumb stays inside the track, including at
/// the two end stops. Flutter's slider handles keyboard, focus and semantics.
class MiuixSlider extends StatefulWidget {
  const MiuixSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
    this.onChangeStart,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.mark,
    this.snapThreshold = .013,
    this.activeColor = miuixBlue,
    this.haptics = true,
    this.semanticsLabel,
    this.semanticFormatterCallback,
  }) : assert(max > min),
       assert(value >= min && value <= max),
       assert(divisions == null || divisions > 0),
       assert(snapThreshold >= 0 && snapThreshold <= 1),
       assert(mark == null || (mark >= min && mark <= max));

  final double min, max, value;
  final double? mark;

  /// Fraction of the range that snaps to the default. Zero disables snapping.
  final double snapThreshold;
  final int? divisions;
  final ValueChanged<double>? onChanged, onChangeStart, onChangeEnd;
  final Color activeColor;
  final bool haptics;
  final String? semanticsLabel;
  final String Function(double)? semanticFormatterCallback;

  @override
  State<MiuixSlider> createState() => _MiuixSliderState();
}

class _MiuixSliderState extends State<MiuixSlider> {
  double? _drag;

  @override
  void didUpdateWidget(MiuixSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onChanged == null ||
        widget.min != oldWidget.min ||
        widget.max != oldWidget.max ||
        widget.divisions != oldWidget.divisions) {
      _drag = null;
    }
  }

  double _step(double input) {
    final count = widget.divisions;
    if (count == null) return input;
    final range = widget.max - widget.min;
    final step = ((input - widget.min) * count / range).round();
    if (step == count) return widget.max;
    return widget.min + range * step / count;
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    final divisions = widget.divisions;
    final stops = divisions != null && divisions <= 8 ? divisions : null;
    final mark = widget.mark;
    final range = widget.max - widget.min;
    double adjust(double input) {
      // A single keyboard or accessibility action starts and ends in one
      // event. It must be possible to step away from the magnet.
      if (_drag == null &&
          divisions != null &&
          ((input - widget.value).abs() * divisions / range).round() <= 1) {
        return input;
      }
      if (mark != null &&
          stops == null &&
          input != widget.min &&
          input != widget.max &&
          (input - mark).abs() < range * widget.snapThreshold) {
        return mark;
      }
      return input;
    }

    void move(double input) {
      final next = adjust(input);
      final previous = _step(_drag ?? widget.value);
      // Material animates each discrete step. Track the pointer continuously
      // and notify the owner only when the rounded selection changes.
      if (divisions != null) setState(() => _drag = next);
      final value = _step(next);
      if (previous == value) return;
      if (widget.haptics &&
          (stops != null ||
              value == widget.min ||
              value == widget.max ||
              value == mark)) {
        HapticFeedback.selectionClick();
      }
      widget.onChanged!(value);
    }

    void finish(double input) {
      final end = _step(_drag ?? adjust(input));
      if (_drag != null) setState(() => _drag = null);
      widget.onChangeEnd?.call(end);
    }

    return MergeSemantics(
      child: Semantics(
        label: widget.semanticsLabel,
        child: SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: widget.activeColor,
            inactiveTrackColor: color.withValues(alpha: .075),
            disabledActiveTrackColor: widget.activeColor.withValues(alpha: .32),
            disabledInactiveTrackColor: Colors.white.withValues(alpha: .22),
            thumbColor: Colors.white,
            disabledThumbColor: Colors.white.withValues(alpha: .77),
            trackHeight: 26,
            trackShape: _CapsuleTrack(
              stops,
              mark == null ? null : (mark - widget.min) / range,
            ),
            thumbShape: const RoundSliderThumbShape(
              enabledThumbRadius: 9,
              disabledThumbRadius: 9,
              elevation: 0,
              pressedElevation: 0,
            ),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 17),
            overlayColor: widget.activeColor.withValues(alpha: .16),
            tickMarkShape: SliderTickMarkShape.noTickMark,
            showValueIndicator: ShowValueIndicator.never,
          ),
          child: SizedBox(
            height: 46,
            child: Slider(
              padding: EdgeInsets.zero,
              value: _drag ?? widget.value,
              min: widget.min,
              max: widget.max,
              divisions: _drag == null ? divisions : null,
              semanticFormatterCallback: widget.semanticFormatterCallback,
              onChangeStart: widget.onChangeStart,
              onChanged: widget.onChanged == null ? null : move,
              onChangeEnd: finish,
            ),
          ),
        ),
      ),
    );
  }
}

class _CapsuleTrack extends SliderTrackShape {
  const _CapsuleTrack(this.stops, this.mark);
  final double? mark;
  final int? stops;

  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    final size = parentBox.size;
    final height = (sliderTheme.trackHeight ?? 26).clamp(
      0.0,
      size.shortestSide,
    );
    return Rect.fromLTWH(
      offset.dx + height / 2,
      offset.dy + (size.height - height) / 2,
      (size.width - height).clamp(1.0, double.infinity),
      height,
    );
  }

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isEnabled = false,
    bool isDiscrete = false,
    required TextDirection textDirection,
  }) {
    final bar = getPreferredRect(
      parentBox: parentBox,
      sliderTheme: sliderTheme,
      offset: offset,
    );
    if (bar.isEmpty) return;
    final rtl = textDirection == TextDirection.rtl;
    final radius = bar.height / 2;
    final full = Rect.fromLTRB(
      bar.left - radius,
      bar.top,
      bar.right + radius,
      bar.bottom,
    );
    final fill = Rect.fromLTRB(
      rtl ? thumbCenter.dx - radius : full.left,
      bar.top,
      rtl ? full.right : thumbCenter.dx + radius,
      bar.bottom,
    );
    final ink = Paint();
    void capsule(Rect rect, Color? enabled, Color? disabled) {
      ink.color = Color.lerp(disabled, enabled, enableAnimation.value)!;
      context.canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(radius)),
        ink,
      );
    }

    capsule(
      full,
      sliderTheme.inactiveTrackColor,
      sliderTheme.disabledInactiveTrackColor,
    );
    capsule(
      fill,
      sliderTheme.activeTrackColor,
      sliderTheme.disabledActiveTrackColor,
    );
    void dot(double fraction) {
      final x = bar.left + bar.width * (rtl ? 1 - fraction : fraction);
      if ((x - thumbCenter.dx).abs() < radius) return;
      ink.color = (rtl ? x > thumbCenter.dx : x < thumbCenter.dx)
          ? Colors.white.withValues(alpha: .55)
          : sliderTheme.activeTrackColor!.withValues(
              alpha: isEnabled ? .28 : .13,
            );
      context.canvas.drawCircle(Offset(x, bar.center.dy), 3, ink);
    }

    if (stops case final int count) {
      for (int i = 0; i <= count; i++) {
        dot(i / count);
      }
    } else if (mark case final double fraction) {
      dot(fraction);
    }
  }
}
