part of 'nexio_ui.dart';

/// The two edges follow the same page clock during navigation. A direct
/// manipulation temporarily takes over, with a softer spring on the tail.
class _CapsuleStrip extends StatefulWidget {
  const _CapsuleStrip({
    required this.children,
    required this.index,
    required this.onSelected,
    required this.extent,
    required this.thickness,
    this.direction = Axis.horizontal,
    this.position,
    this.indicatorKey,
    this.labelAt,
    this.segmented = false,
  });

  final List<Widget> children;
  final int index;
  final ValueChanged<int> onSelected;
  final Axis direction;
  final double extent, thickness;
  final Animation<double>? position;
  final Key? indicatorKey;
  final String Function(int)? labelAt;
  final bool segmented;

  @override
  State<_CapsuleStrip> createState() => _CapsuleStripState();
}

class _CapsuleStripState extends State<_CapsuleStrip>
    with TickerProviderStateMixin {
  bool get vertical => widget.direction == Axis.vertical;
  double get sign =>
      !vertical && Directionality.of(context) == TextDirection.rtl ? -1 : 1;
  int get last => widget.children.length - 1;
  double get inset => vertical || widget.segmented ? 0 : 4;
  double get stride => widget.extent - 2 * inset / widget.children.length;
  AnimationController edge() => AnimationController.unbounded(
    vsync: this,
    value: widget.index.toDouble(),
  );
  late final AnimationController start, end;
  late final depth = AnimationController(vsync: this);

  @override
  void initState() {
    super.initState();
    start = edge();
    end = edge();
    widget.position?.addListener(handoff);
  }

  double? drag;
  double trail = 0;
  int? pointer, target;

  // A long press can finish its preview before the page starts to move.
  // Giving the page control any earlier would jump back on finger-up.
  void handoff() {
    if (target == null ||
        pointer != null ||
        target != widget.index ||
        start.isAnimating ||
        end.isAnimating) {
      return;
    }
    final page = widget.position;
    if (page == null) {
      target = null;
    } else if (page.value == target) {
      setState(() => target = null);
    }
  }

  @override
  void didUpdateWidget(_CapsuleStrip old) {
    super.didUpdateWidget(old);
    if (widget.position != old.position) {
      old.position?.removeListener(handoff);
      widget.position?.addListener(handoff);
    }
    if (widget.direction != old.direction ||
        widget.children.length != old.children.length ||
        widget.extent != old.extent) {
      drag = null;
      pointer = target = null;
      depth.value = 0;
      start.value = end.value = widget.index.toDouble();
    } else if (widget.index != old.index && target != widget.index) {
      drag = null;
      target = null;
      if (widget.position == null) settle(widget.index);
    } else if (widget.position != old.position) {
      handoff();
    }
  }

  @override
  void dispose() {
    widget.position?.removeListener(handoff);
    depth.dispose();
    start.dispose();
    end.dispose();
    super.dispose();
  }

  Future<void> spring(AnimationController edge, double target, bool leading) =>
      edge.animateWith(
        SpringSimulation(
          SpringDescription.withDampingRatio(
            mass: 1,
            stiffness: leading ? 260 : 165,
            ratio: leading ? .72 : .8,
          ),
          edge.value,
          target,
          edge.velocity,
          tolerance: const Tolerance(distance: .0004, velocity: .012),
          snapToEnd: true,
        ),
      );

  Future<void> settle(int index) async {
    target = index;
    final to = index.toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      start.value = end.value = to;
    } else {
      final forward = to > (start.value + end.value) / 2;
      await Future.wait([
        spring(start, to, !forward),
        spring(end, to, forward),
      ]);
    }
    if (mounted) handoff();
  }

  double page(Offset point) {
    final p = ((vertical ? point.dy : point.dx) - inset) / stride - .5;
    return sign < 0 ? last - p : p;
  }

  void depress(bool held) {
    if (MediaQuery.disableAnimationsOf(context)) return;
    depth.animateWith(
      SpringSimulation(
        SpringDescription.withDurationAndBounce(
          duration: Duration(milliseconds: held ? 150 : 400),
        ),
        depth.value,
        held ? 1 : 0,
        depth.velocity,
        snapToEnd: true,
      ),
    );
  }

  void press(PointerDownEvent e) {
    if (pointer != null || e.buttons & kPrimaryButton == 0) return;
    pointer = e.pointer;
    depress(true);
    final index = page(e.localPosition).round().clamp(0, last);
    if (index == (target ?? widget.index)) return;
    final external = widget.position;
    if (target == null && external != null) {
      start.value = end.value = external.value;
    }
    settle(index);
    if (external != null) setState(() {});
  }

  void lift(PointerEvent e) {
    if (pointer != e.pointer) return;
    pointer = null;
    depress(false);
    if (drag != null) {
      if (e is PointerCancelEvent) finish();
      return;
    }
    if (target == null) return;
    // A tap shorter than a frame has no visible preview to preserve.
    final external = widget.position;
    if (external != null &&
        start.value == external.value &&
        end.value == external.value) {
      start.stop();
      end.stop();
      setState(() => target = null);
      return;
    }
    followSelection();
  }

  void followSelection() {
    WidgetsBinding.instance.ensureVisualUpdate();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || pointer != null || target == null) return;
      if (widget.index == target) {
        handoff();
      } else {
        settle(widget.index);
      }
    });
  }

  void begin(DragStartDetails event) {
    final down = page(event.localPosition);
    final external = target == null ? widget.position?.value : null;
    final current = external ?? (start.value + end.value) / 2;
    target = null;
    trail = 0;
    drag = (current - down).abs() <= .55
        ? current
        : down.clamp(0.0, last.toDouble());
    start.value = end.value = drag!;
    setState(() {});
  }

  void move(DragUpdateDetails event) {
    if (drag == null) return;
    final delta = event.primaryDelta! * sign;
    final value = drag = (drag! + delta / stride).clamp(0.0, last.toDouble());
    trail = .55 * trail + .45 * delta;
    final tail = MediaQuery.disableAnimationsOf(context)
        ? 0.0
        : (4 * trail).clamp(-20.0, 20.0) / stride;
    start.value = math.max(0, value - math.max(0, tail));
    end.value = math.min(last.toDouble(), value - math.min(0, tail));
  }

  void finish([DragEndDetails? details]) {
    if (drag == null) return;
    final speed = (details?.primaryVelocity ?? 0) * sign;
    var target = details == null ? widget.index : drag!.round();
    if (speed.abs() >= 420) {
      target = speed > 0
          ? math.max(target, widget.index + 1)
          : math.min(target, widget.index - 1);
      target = target.clamp(0, last);
    }
    setState(() => drag = null);
    settle(target);
    if (target == widget.index) return;
    widget.onSelected(target);
    followSelection();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final position = drag == null && target == null ? widget.position : null;
    final length = widget.extent * widget.children.length;
    final dir = sign;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final width = vertical ? widget.thickness - 8 : stride - 1;
    final height = widget.segmented
        ? widget.thickness
        : vertical
        ? stride - 4
        : widget.thickness - 8;
    return GestureDetector(
      excludeFromSemantics: true,
      dragStartBehavior: DragStartBehavior.down,
      onHorizontalDragStart: vertical ? null : begin,
      onHorizontalDragUpdate: vertical ? null : move,
      onHorizontalDragEnd: vertical ? null : finish,
      onHorizontalDragCancel: vertical ? null : finish,
      onVerticalDragStart: vertical ? begin : null,
      onVerticalDragUpdate: vertical ? move : null,
      onVerticalDragEnd: vertical ? finish : null,
      onVerticalDragCancel: vertical ? finish : null,
      child: Listener(
        onPointerDown: press,
        onPointerUp: lift,
        onPointerCancel: lift,
        child: SizedBox(
          width: vertical ? widget.thickness : length,
          height: vertical ? length : widget.thickness,
          child: Stack(
            alignment: AlignmentDirectional.topStart,
            children: [
              AnimatedBuilder(
                animation: Listenable.merge([
                  if (position != null) position else ...[start, end],
                  depth,
                ]),
                builder: (_, child) {
                  final a = (position?.value ?? start.value).clamp(
                    0.0,
                    last.toDouble(),
                  );
                  final b = (position?.value ?? end.value).clamp(
                    0.0,
                    last.toDouble(),
                  );
                  final delta = (inset + (a + b) * .5 * stride) * dir;
                  final trail = (b - a) * stride;
                  final shrink = reduced ? 0.0 : depth.value * 4;
                  return Transform.translate(
                    offset: vertical ? Offset(0, delta) : Offset(delta, 0),
                    child: SizedBox(
                      width: vertical ? widget.thickness : stride,
                      height: vertical ? stride : widget.thickness,
                      child: Center(
                        child: Transform.scale(
                          scaleX: 1 + ((vertical ? 0 : trail) - shrink) / width,
                          scaleY:
                              1 + ((vertical ? trail : 0) - shrink) / height,
                          child: child,
                        ),
                      ),
                    ),
                  );
                },
                child: Container(
                  key: widget.indicatorKey,
                  width: width,
                  height: height,
                  decoration: ShapeDecoration(
                    color: theme.brightness == Brightness.dark
                        ? Colors.white.withValues(alpha: .1)
                        : Colors.black.withValues(alpha: .06),
                    shape: const StadiumBorder(),
                  ),
                ),
              ),
              Flex(
                direction: widget.direction,
                children: [
                  for (final (i, item) in widget.children.indexed)
                    SizedBox(
                      width: vertical
                          ? null
                          : stride +
                                (i == 0 ? inset : 0) +
                                (i == last ? inset : 0),
                      height: vertical ? stride : null,
                      child: Semantics(
                        selected: i == widget.index,
                        child: NexioPress(
                          label: widget.labelAt?.call(i),
                          onTap: () => widget.onSelected(i),
                          child: Padding(
                            padding: EdgeInsetsDirectional.only(
                              start: i == 0 ? inset : 0,
                              end: i == last ? inset : 0,
                            ),
                            child: widget.labelAt == null
                                ? item
                                : ExcludeSemantics(child: item),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
