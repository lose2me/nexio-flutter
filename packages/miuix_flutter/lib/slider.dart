part of 'miuix_flutter.dart';

/// A capsule slider. The white thumb stays inside the track, including at
/// the two end stops. Flutter's slider handles keyboard, focus and semantics.
class MiuixSlider extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    final stops = divisions != null && divisions! <= 8 ? divisions : null;
    double adjust(double input) {
      final point = mark;
      // Keyboard and accessibility actions advance by exactly one division.
      // Never pull that step back onto the mark.
      if (divisions != null &&
          ((input - value).abs() * divisions! / (max - min)).round() <= 1) {
        return input;
      }
      if (point != null &&
          stops == null &&
          input != min &&
          input != max &&
          (input - point).abs() < (max - min) * snapThreshold) {
        return point;
      }
      return input;
    }

    return Semantics(
      label: semanticsLabel,
      child: SliderTheme(
        data: SliderTheme.of(context).copyWith(
          activeTrackColor: activeColor,
          inactiveTrackColor: color.withValues(alpha: .075),
          disabledActiveTrackColor: activeColor.withValues(alpha: .32),
          disabledInactiveTrackColor: color.withValues(alpha: .04),
          thumbColor: Colors.white,
          disabledThumbColor: Colors.white.withValues(alpha: .77),
          trackHeight: 26,
          trackShape: _CapsuleTrack(stops),
          thumbShape: const RoundSliderThumbShape(
            enabledThumbRadius: 9,
            disabledThumbRadius: 9,
            elevation: 0,
            pressedElevation: 0,
          ),
          overlayShape: const RoundSliderOverlayShape(overlayRadius: 17),
          overlayColor: activeColor.withValues(alpha: .16),
          tickMarkShape: SliderTickMarkShape.noTickMark,
          showValueIndicator: ShowValueIndicator.never,
        ),
        child: SizedBox(
          height: 46,
          child: Slider(
            padding: EdgeInsets.zero,
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            semanticFormatterCallback: semanticFormatterCallback,
            onChangeStart: onChangeStart,
            onChanged: onChanged == null
                ? null
                : (raw) {
                    final v = adjust(raw);
                    if (v == value) return;
                    if (haptics &&
                        (stops != null || v == min || v == max || v == mark)) {
                      HapticFeedback.selectionClick();
                    }
                    onChanged!(v);
                  },
            onChangeEnd: onChangeEnd == null
                ? null
                : (v) => onChangeEnd!(adjust(v)),
          ),
        ),
      ),
    );
  }
}

class _CapsuleTrack extends SliderTrackShape {
  const _CapsuleTrack(this.stops);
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
    if (stops case final int count) {
      for (int i = 0; i <= count; i++) {
        final x = bar.left + bar.width * i / count;
        if ((x - thumbCenter.dx).abs() < radius) continue;
        ink.color = (rtl ? x > thumbCenter.dx : x < thumbCenter.dx)
            ? Colors.white.withValues(alpha: .55)
            : sliderTheme.activeTrackColor!.withValues(
                alpha: isEnabled ? .28 : .13,
              );
        context.canvas.drawCircle(Offset(x, bar.center.dy), 3, ink);
      }
    }
  }
}
