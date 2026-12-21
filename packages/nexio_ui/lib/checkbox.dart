part of 'nexio_ui.dart';

/// NexioUI's round checkbox. A null value is a partial selection, so the
/// check contracts into a dash instead of switching to a different icon.
class NexioCheckbox extends StatelessWidget {
  const NexioCheckbox({
    super.key,
    required this.value,
    required this.onTap,
    required this.label,
    this.uncheckedColor,
    this.haptics = true,
  });

  final bool? value;
  final VoidCallback? onTap;
  final String label;
  final Color? uncheckedColor;
  final bool haptics;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onTap != null;
    void tap() {
      if (haptics) HapticFeedback.selectionClick();
      onTap!();
    }

    return Semantics(
      checked: value ?? false,
      mixed: value == null,
      enabled: enabled,
      label: label,
      onTap: enabled ? tap : null,
      excludeSemantics: true,
      child: NexioPress(
        onTap: enabled ? tap : null,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            NexioCheckMark(value: value, uncheckedColor: uncheckedColor),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  color: scheme.onSurface.withValues(alpha: .6),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Animated check for a row that owns its label, focus and tap action.
class NexioCheckMark extends StatelessWidget {
  const NexioCheckMark({super.key, required this.value, this.uncheckedColor});
  final bool? value;
  final Color? uncheckedColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final mark = _CheckTween.target(value);
    return Semantics(
      checked: value ?? false,
      mixed: value == null,
      child: TweenAnimationBuilder<_Mark>(
        tween: _CheckTween(begin: mark, end: mark),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 300),
        builder: (context, state, _) => CustomPaint(
          size: const Size.square(26),
          painter: _CheckPainter(
            state,
            Color.lerp(
              uncheckedColor ??
                  scheme.onSurface.withValues(
                    alpha: scheme.brightness == Brightness.dark ? .06 : .04,
                  ),
              scheme.primary,
              state.fill,
            )!,
            scheme.onPrimary,
          ),
        ),
      ),
    );
  }
}

typedef _Mark = ({
  double fill,
  double alpha,
  double start,
  double end,
  double dash,
});

/// Preserve the current stroke if the user changes the selection mid-flight.
class _CheckTween extends Tween<_Mark> {
  _CheckTween({required super.begin, required super.end});

  static _Mark target(bool? value) => value == false
      ? (fill: 0.0, alpha: 0.0, start: .1, end: .1, dash: 0.0)
      : (
          fill: 1.0,
          alpha: 1.0,
          start: .186,
          end: .803,
          dash: value == null ? 1.0 : 0.0,
        );

  @override
  _Mark lerp(double t) {
    final a = begin!, b = end!;
    final on = b.fill == 1;
    double progress(int ms) =>
        Curves.fastOutSlowIn.transform((t * 300 / ms).clamp(0.0, 1.0));
    double mix(double x, double y, int ms) => x + (y - x) * progress(ms);
    double stroke = mix(a.end, b.end, 300);
    if (on && a.end < b.end) {
      stroke = t <= 2 / 3
          ? mix(a.end, .85, 200)
          : .85 + (b.end - .85) * Curves.fastOutSlowIn.transform(t * 3 - 2);
    }
    return (
      fill: mix(a.fill, b.fill, 300),
      alpha: mix(a.alpha, b.alpha, on ? 10 : 150),
      start: mix(a.start, b.start, on ? 200 : 300),
      end: stroke,
      dash: mix(a.dash, b.dash, b.dash == 1 ? 200 : 150),
    );
  }
}

class _CheckPainter extends CustomPainter {
  const _CheckPainter(this.mark, this.fill, this.ink);
  final _Mark mark;
  final Color fill, ink;
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    canvas.drawCircle(center, center.dx, Paint()..color = fill);
    if (mark.alpha == 0) return;
    final unit = size.width / 23;
    final a = Offset.lerp(
      Offset(5, 9.4) * unit,
      Offset(5, 11.5) * unit,
      mark.dash,
    )!;
    final b = Offset.lerp(Offset(10.3, 14.9) * unit, center, mark.dash)!;
    final c = Offset.lerp(
      Offset(17.9, 5.1) * unit,
      Offset(17.9, 11.5) * unit,
      mark.dash,
    )!;
    final first = (b - a).distance;
    final turn = first / (first + (c - b).distance);
    Offset point(double pos) => pos <= turn
        ? Offset.lerp(a, b, pos / turn)!
        : Offset.lerp(b, c, (pos - turn) / (1 - turn))!;
    final from = point(mark.start), to = point(mark.end);
    final path = Path()..moveTo(from.dx, from.dy);
    if (mark.start < turn && turn < mark.end) path.lineTo(b.dx, b.dy);
    path.lineTo(to.dx, to.dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = ink.withValues(alpha: ink.a * mark.alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * .09
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter old) =>
      old.mark != mark || old.ink != ink || old.fill != fill;
}
