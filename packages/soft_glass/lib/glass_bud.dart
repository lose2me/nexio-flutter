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
  });
  final bool visible;
  final Size size;
  final Widget child;
  final GlassMaterial material;
  final AxisDirection source;
  final Rect? neighbor;
  final Color? accent, baseTint;

  @override
  State<GlassBud> createState() => _BudState();
}

class _BudState extends State<GlassBud> with SingleTickerProviderStateMixin {
  late final motion = AnimationController.unbounded(vsync: this);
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
    final base =
        widget.baseTint ??
        (dark ? const Color(0xB529292C) : const Color(0xA8FFFFFF));
    final solid = widget.material == GlassMaterial.solid;
    final direction = switch (widget.source) {
      AxisDirection.up => const Offset(0, -1),
      AxisDirection.down => const Offset(0, 1),
      AxisDirection.left => const Offset(-1, 0),
      AxisDirection.right => const Offset(1, 0),
    };
    final dock = widget.neighbor;
    final accent = widget.accent;
    final size = widget.size;
    return AnimatedBuilder(
      animation: motion,
      child: widget.child,
      builder: (context, child) {
        final p = motion.value.clamp(0.0, 1.1);
        if (p == 0) return const SizedBox.shrink();
        final progress = math.min(p, 1.0);
        final scale = .32 + .68 * p;
        final offset = Offset(
          direction.dx * (size.width * (1 - scale) + 14 * (1 - p)),
          direction.dy * (size.height * (1 - scale) + 14 * (1 - p)),
        );
        final body = Rect.fromCenter(
          center: size.center(Offset.zero) + offset,
          width: size.width * scale,
          height: size.height * scale,
        );
        final t = ((progress - .5) / .4).clamp(0.0, 1.0);
        final blur = 8 * (1 - progress);
        final tint = accent == null
            ? base
            : Color.lerp(
                base,
                accent.withValues(
                  alpha: solid
                      ? 1
                      : dark
                      ? .62
                      : .72,
                ),
                progress,
              )!;
        final interactive = widget.visible && p >= .5;
        return SizedBox.fromSize(
          size: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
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
                          child: Opacity(
                            opacity: math.min(1.0, p / .12),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(
                                  size.shortestSide / 2,
                                ),
                                boxShadow: accent == null || solid
                                    ? null
                                    : [
                                        BoxShadow(
                                          color: accent.withValues(
                                            alpha: .4 * progress,
                                          ),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                              ),
                              child: SoftGlass(
                                material: widget.material,
                                tint: tint,
                                radius: size.shortestSide / 2,
                                shadow: accent == null,
                                child: Opacity(
                                  opacity: t * t * (3 - 2 * t),
                                  child: ImageFiltered(
                                    enabled: blur > .05 && !solid,
                                    imageFilter: ui.ImageFilter.blur(
                                      sigmaX: blur,
                                      sigmaY: blur,
                                    ),
                                    child: child!,
                                  ),
                                ),
                              ),
                            ),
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
