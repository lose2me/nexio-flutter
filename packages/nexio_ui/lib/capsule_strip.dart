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
    this.segmented = false,
  });

  final List<Widget> children;
  final int index;
  final ValueChanged<int> onSelected;
  final Axis direction;
  final double extent, thickness;
  final Animation<double>? position;
  final Key? indicatorKey;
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
  AnimationController edge() => AnimationController.unbounded(
    vsync: this,
    value: widget.index.toDouble(),
  );
  late final AnimationController start, end;
  late final Listenable edges;

  @override
  void initState() {
    super.initState();
    start = edge();
    end = edge();
    edges = Listenable.merge([start, end]);
  }

  double? drag;
  double trail = 0;
  int? preview, released;

  @override
  void didUpdateWidget(_CapsuleStrip old) {
    super.didUpdateWidget(old);
    if (widget.direction != old.direction ||
        widget.children.length != old.children.length ||
        widget.extent != old.extent) {
      drag = null;
      released = preview = null;
      start.value = end.value = widget.index.toDouble();
    } else if (widget.index != old.index && released != widget.index) {
      drag = null;
      released = null;
      if (widget.position == null && preview != widget.index) {
        settle(widget.index);
      }
    }
  }

  @override
  void dispose() {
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
    final target = index.toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      start.value = end.value = target;
    } else {
      final forward = target > (start.value + end.value) / 2;
      await Future.wait([
        spring(start, target, !forward),
        spring(end, target, forward),
      ]);
    }
    // Hand control back so the next page swipe drives the indicator too.
    if (mounted && released == index) setState(() => released = null);
  }

  double page(Offset point) {
    final p = (vertical ? point.dy : point.dx) / widget.extent - .5;
    return sign < 0 ? last - p : p;
  }

  void press(PointerDownEvent e) {
    if (preview != null || e.buttons & kPrimaryButton == 0) return;
    preview = page(e.localPosition).round().clamp(0, last);
    if (preview != widget.index) settle(preview!);
  }

  void lift(PointerEvent e) {
    final target = preview;
    if (target == null) return;
    WidgetsBinding.instance.ensureVisualUpdate();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || preview != target) return;
      preview = null;
      if (widget.index != target) settle(widget.index);
    });
  }

  void begin(DragStartDetails event) {
    final down = page(event.localPosition);
    final external = released == null ? widget.position?.value : null;
    final current = external ?? (start.value + end.value) / 2;
    preview = released = null;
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
    final value = drag = (drag! + delta / widget.extent).clamp(
      0.0,
      last.toDouble(),
    );
    trail = .55 * trail + .45 * delta;
    final tail = MediaQuery.disableAnimationsOf(context)
        ? 0.0
        : (4 * trail).clamp(-20.0, 20.0) / widget.extent;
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
    setState(() {
      drag = null;
      released = target;
    });
    settle(target);
    if (target == widget.index) return;
    widget.onSelected(target);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && drag == null && widget.index != target) {
        released = widget.index;
        settle(widget.index);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final position = drag == null && released == null ? widget.position : null;
    final length = widget.extent * widget.children.length;
    final dir = sign;
    final reduced = MediaQuery.disableAnimationsOf(context);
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
        onPointerDown: widget.segmented ? press : null,
        onPointerUp: widget.segmented ? lift : null,
        onPointerCancel: (e) {
          lift(e);
          finish();
        },
        child: SizedBox(
          width: vertical ? widget.thickness : length,
          height: vertical ? length : widget.thickness,
          child: Stack(
            alignment: AlignmentDirectional.topStart,
            children: [
              AnimatedBuilder(
                animation: position ?? edges,
                builder: (_, child) {
                  final a = (position?.value ?? start.value).clamp(
                    0.0,
                    last.toDouble(),
                  );
                  final b = (position?.value ?? end.value).clamp(
                    0.0,
                    last.toDouble(),
                  );
                  final delta = (a + b) * .5 * widget.extent * dir;
                  final scale = 1.0 + (b - a).abs();
                  return Transform.translate(
                    offset: vertical ? Offset(0, delta) : Offset(delta, 0),
                    child: Transform.scale(
                      scaleX: vertical ? 1 : scale,
                      scaleY: vertical ? scale : 1,
                      child: child,
                    ),
                  );
                },
                child: AnimatedScale(
                  scale: drag == null || reduced ? 1 : 1.045,
                  duration: reduced
                      ? Duration.zero
                      : const Duration(milliseconds: 135),
                  child: SizedBox(
                    width: vertical ? widget.thickness : widget.extent,
                    height: vertical ? widget.extent : widget.thickness,
                    child: Container(
                      key: widget.indicatorKey,
                      margin: widget.segmented
                          ? const EdgeInsets.symmetric(horizontal: .5)
                          : const EdgeInsets.all(4),
                      decoration: ShapeDecoration(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: theme.brightness == Brightness.dark
                              ? .10
                              : .06,
                        ),
                        shape: const StadiumBorder(),
                      ),
                    ),
                  ),
                ),
              ),
              Flex(
                direction: widget.direction,
                children: [
                  for (final (i, item) in widget.children.indexed)
                    Expanded(
                      child: Semantics(
                        selected: i == widget.index,
                        child: NexioPress(
                          onTap: () => widget.onSelected(i),
                          child: item,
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
