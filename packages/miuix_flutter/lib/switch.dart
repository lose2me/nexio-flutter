part of 'miuix_flutter.dart';

// Adapted from NexioUI 0.2.1 Switch and CouiSwitchMotion (Apache-2.0).
class MiuixSwitch extends StatefulWidget {
  const MiuixSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor = miuixBlue,
    this.haptics = true,
    this.label,
  });
  final bool value, haptics;
  final ValueChanged<bool>? onChanged;
  final Color activeColor;
  final String? label;
  @override
  State<MiuixSwitch> createState() => _SwitchState();
}

class _SwitchState extends State<MiuixSwitch> with TickerProviderStateMixin {
  static final _toggle = SpringDescription.withDurationAndBounce(
    duration: const Duration(milliseconds: 400),
    bounce: .3,
  );
  static final _attach = SpringDescription.withDurationAndBounce(
    duration: const Duration(milliseconds: 400),
    bounce: .2,
  );
  static final _focus = SpringDescription.withDurationAndBounce(
    duration: const Duration(milliseconds: 300),
  );
  late final thumb = AnimationController.unbounded(vsync: this, value: target);
  late final outline = AnimationController(vsync: this);
  late final paint = Listenable.merge([thumb, outline]);
  bool get enabled => widget.onChanged != null;
  double get target => widget.value ? 22 : 0;
  double get sign => Directionality.of(context) == TextDirection.rtl ? -1 : 1;
  bool reduce = false, stretch = false;
  double? origin, release;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce && thumb.isAnimating) thumb.value = target;
  }

  @override
  void didUpdateWidget(MiuixSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value ||
        (oldWidget.onChanged != null && !enabled)) {
      origin = null;
      settle();
    }
  }

  void settle() {
    final velocity = release;
    release = null;
    stretch = velocity == null;
    if (!enabled || reduce || thumb.value == target) {
      thumb.value = target;
      return;
    }
    thumb.animateWith(
      SpringSimulation(
        stretch ? _toggle : _attach,
        thumb.value,
        target,
        velocity ?? thumb.velocity,
        tolerance: const Tolerance(distance: .05, velocity: .05),
        snapToEnd: true,
      ),
    );
  }

  void change(bool value) {
    if (value == widget.value) return;
    if (widget.haptics) HapticFeedback.selectionClick();
    widget.onChanged!(value);
  }

  void start(DragStartDetails event) {
    thumb.stop();
    release = null;
    origin = event.localPosition.dx * sign - thumb.value;
    setState(() => stretch = false);
  }

  void move(DragUpdateDetails event) {
    if (origin == null) return;
    thumb.value = (event.localPosition.dx * sign - origin!).clamp(0.0, 22.0);
  }

  void end(DragEndDetails event) {
    if (origin == null) return;
    origin = null;
    final speed = event.velocity.pixelsPerSecond.dx * sign;
    final limit = 1000 / MediaQuery.devicePixelRatioOf(context);
    release = speed.clamp(-limit, limit);
    final next = speed.abs() >= limit ? speed > 0 : thumb.value > 11;
    change(next);
    // The owner may decline a change. Settle on its actual value either way.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && release != null) settle();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void cancel() {
    if (origin == null) return;
    origin = null;
    thumb.value = target;
  }

  void highlight(bool visible) {
    final to = visible ? 1.0 : 0.0;
    if (reduce) {
      outline.value = to;
    } else {
      outline.animateWith(
        SpringSimulation(
          _focus,
          outline.value,
          to,
          outline.velocity,
          snapToEnd: true,
        ),
      );
    }
  }

  @override
  void dispose() {
    thumb.dispose();
    outline.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final toggle = enabled ? () => change(!widget.value) : null;
    return Semantics(
      label: widget.label,
      toggled: widget.value,
      enabled: enabled,
      onTap: toggle,
      child: FocusableActionDetector(
        enabled: enabled,
        onShowFocusHighlight: highlight,
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              toggle?.call();
              return null;
            },
          ),
        },
        child: Listener(
          onPointerCancel: (_) => cancel(),
          child: GestureDetector(
            excludeFromSemantics: true,
            behavior: HitTestBehavior.opaque,
            dragStartBehavior: DragStartBehavior.down,
            onTap: toggle,
            onHorizontalDragStart: enabled ? start : null,
            onHorizontalDragUpdate: enabled ? move : null,
            onHorizontalDragEnd: enabled ? end : null,
            onHorizontalDragCancel: enabled ? cancel : null,
            child: RepaintBoundary(
              child: CustomPaint(
                size: const Size.square(48),
                painter: _SwitchPainter(
                  repaint: paint,
                  thumb: thumb,
                  outline: outline,
                  stretch: stretch,
                  enabled: enabled,
                  rtl: sign < 0,
                  dark: Theme.of(context).brightness == Brightness.dark,
                  color: widget.activeColor,
                  density: MediaQuery.devicePixelRatioOf(context),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SwitchPainter extends CustomPainter {
  const _SwitchPainter({
    required super.repaint,
    required this.thumb,
    required this.outline,
    required this.stretch,
    required this.enabled,
    required this.rtl,
    required this.dark,
    required this.color,
    required this.density,
  });
  final Animation<double> thumb, outline;
  final bool stretch, enabled, rtl, dark;
  final Color color;
  final double density;

  @override
  void paint(Canvas canvas, Size size) {
    final p = (thumb.value / 22).clamp(0.0, 1.0);
    final track = RRect.fromRectAndRadius(
      Rect.fromCenter(center: size.center(Offset.zero), width: 48, height: 26),
      const Radius.circular(13),
    );
    final paint = Paint();
    if (enabled && outline.value > 0) {
      canvas.drawRRect(
        track.inflate(3),
        paint..color = color.withValues(alpha: .4 * outline.value),
      );
    }
    final off = dark ? const Color(0xff505050) : const Color(0xffe5e5e5);
    paint.color = enabled
        ? Color.lerp(off, color, p)!
        : p == 1
        ? color.withValues(alpha: .3)
        : off.withAlpha(128);
    canvas.drawRRect(track, paint);

    // The thumb grows from 20 to 26 dp at 34.7% of its travel on a tap.
    // Direct manipulation keeps its original shape under the finger.
    const peak = .34725848;
    final width = stretch
        ? 20 + 6 * (p < peak ? p / peak : (1 - p) / (1 - peak))
        : 20.0;
    final x = rtl ? 22 - thumb.value : thumb.value;
    final knob = RRect.fromLTRBR(
      track.left + 3 + x,
      track.top + 3,
      track.left + 3 + x + width,
      track.bottom - 3,
      const Radius.circular(10),
    );
    if (enabled) {
      canvas.save();
      canvas.clipRRect(track);
      canvas.drawRRect(
        knob.shift(Offset(0, 4 / density)),
        paint
          ..color = const Color(0x19000000)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 5.12 / density),
      );
      paint.maskFilter = null;
    }
    paint.color = enabled
        ? Colors.white
        : dark
        ? const Color(0x29ffffff)
        : const Color(0x8affffff);
    canvas.drawRRect(knob, paint);
    if (enabled) canvas.restore();
  }

  @override
  bool shouldRepaint(_SwitchPainter old) =>
      old.stretch != stretch ||
      old.enabled != enabled ||
      old.rtl != rtl ||
      old.dark != dark ||
      old.color != color ||
      old.density != density;
}
