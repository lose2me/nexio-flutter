part of 'soft_glass.dart';

/// Spring-driven capsule emerging from a nearby control. [neighbor] is the
/// dock's rectangle relative to the top left of the resting capsule. Keep
/// this widget mounted while changing [visible] so it can retract and reverse.
class GlassBud extends StatefulWidget {
  const GlassBud({
    super.key,
    required this.visible,
    required this.size,
    required this.child,
    this.material = GlassMaterial.soft,
    this.source = AxisDirection.down,
    this.neighbor,
    this.accent,
    this.baseTint,
    this.control,
  });
  final bool visible;
  final Size size;
  final Widget child;
  final GlassMaterial material;
  final AxisDirection source;
  final Rect? neighbor;

  /// A steady colored button with a fading label. Without an accent the
  /// neutral capsule also blurs the icon as it emerges.
  final Color? accent;
  final Color? baseTint;

  /// Give a neutral bud the same lens and shadow as the adjacent control.
  final GlassControl? control;

  @override
  State<GlassBud> createState() => _BudState();
}

class _BudState extends State<GlassBud> with SingleTickerProviderStateMixin {
  late final motion = AnimationController.unbounded(vsync: this);
  late final reveal = motion.drive(
    Animatable<double>.fromCallback((p) {
      final t = ((p - .5) / .4).clamp(0.0, 1.0);
      return t * t * (3 - 2 * t);
    }),
  );
  bool instant = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    instant =
        MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled;
    if (instant || !motion.isAnimating) _animate();
  }

  @override
  void didUpdateWidget(GlassBud oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible != oldWidget.visible) _animate();
  }

  void _animate() {
    final show = widget.visible;
    final end = show ? 1.0 : 0.0;
    if (instant) {
      motion.value = end;
      return;
    }
    if (motion.value == end && !motion.isAnimating) return;
    final frequency = show ? 10.8 : 18.0;
    motion.animateWith(
      SpringSimulation(
        SpringDescription.withDampingRatio(
          mass: 1,
          stiffness: frequency * frequency,
          ratio: show ? .75 : .92,
        ),
        motion.value,
        end,
        motion.velocity,
        tolerance: const Tolerance(distance: .002, velocity: .125),
        snapToEnd: true,
      ),
    );
  }

  @override
  void dispose() {
    motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final solid = widget.material == GlassMaterial.solid;
    final base =
        widget.baseTint ??
        widget.control?._tint(dark, solid) ??
        (dark ? const Color(0xB529292C) : const Color(0xA8FFFFFF));
    final direction = switch (widget.source) {
      AxisDirection.up => const Offset(0, -1),
      AxisDirection.down => const Offset(0, 1),
      AxisDirection.left => const Offset(-1, 0),
      AxisDirection.right => const Offset(1, 0),
    };
    final dock = widget.neighbor;
    final accent = widget.accent;
    final size = widget.size;
    final tint =
        accent?.withValues(
          alpha: solid
              ? 1
              : dark
              ? .55
              : .65,
        ) ??
        base;
    // A colored bud scales around the bottom of its 12 dp outer gutters.
    // Keep both the lens and its tint stable while moving the whole surface.
    final padding = accent != null ? 24.0 : 0.0;
    return AnimatedBuilder(
      animation: motion,
      child: SoftGlass(
        material: widget.material,
        control: accent == null ? widget.control : GlassControl.button,
        tint: tint,
        radius: size.shortestSide / 2,
        shadow: accent == null,
        child: FadeTransition(
          opacity: reveal,
          child: accent != null || solid
              ? widget.child
              : AnimatedBuilder(
                  animation: motion,
                  child: widget.child,
                  builder: (context, child) {
                    final blur = 8 * (1 - motion.value.clamp(0.0, 1.0));
                    return ImageFiltered(
                      enabled: blur > .05,
                      imageFilter: ui.ImageFilter.blur(
                        sigmaX: blur,
                        sigmaY: blur,
                      ),
                      child: child,
                    );
                  },
                ),
        ),
      ),
      builder: (context, child) {
        final p = motion.value.clamp(0.0, 1.1);
        if (p == 0) return const SizedBox.shrink();
        final scale = .32 + .68 * p;
        final offset = Offset(
          direction.dx * ((size.width + padding) * (1 - scale) + 14 * (1 - p)),
          direction.dy * ((size.height + padding) * (1 - scale) + 14 * (1 - p)),
        );
        final body = Rect.fromCenter(
          center: size.center(Offset.zero) + offset,
          width: size.width * scale,
          height: size.height * scale,
        );
        final interactive = widget.visible && p >= .5;
        return SizedBox.fromSize(
          size: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                // Opacity is a repaint boundary. Keep the moving transforms
                // inside it so the lens observes its current screen position.
                child: Opacity(
                  opacity: math.min(1.0, p / .12),
                  child: Transform.translate(
                    offset: offset,
                    child: Transform.scale(
                      scale: scale,
                      child: IgnorePointer(
                        ignoring: !interactive,
                        child: ExcludeSemantics(
                          excluding: !interactive,
                          child: ExcludeFocus(
                            excluding: !interactive,
                            child: child!,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (dock != null && !solid)
                GlassMelt(
                  first: body,
                  second: dock,
                  firstTint: tint,
                  secondTint: base,
                ),
            ],
          ),
        );
      },
    );
  }
}
