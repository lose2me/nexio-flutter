// Glass drag and highlight motion from NexioUI's TextButton and DropdownPanel.
part of 'nexio_ui.dart';

/// A position in unit coordinates, radius relative to the shorter dimension
/// and press progress. The light is absent once the surface settles.
typedef NexioButtonLight = ({Offset position, double radius, double progress});

typedef NexioButtonSurface =
    Widget Function(
      BuildContext context,
      Color fill,
      NexioButtonLight? light,
      Widget child,
    );

// Menus respond to their aspect ratio. Text buttons use a fixed ratio of one.
Matrix4 _glassDrag(Size size, Offset delta, double progress, {double? aspect}) {
  if (delta == Offset.zero && progress == 0) return Matrix4.identity();
  final side = size.shortestSide;
  final scale = 1 + .04 * progress;
  final stretch = delta == Offset.zero ? 0.0 : .008 / (side * delta.distance);
  final ratio = aspect ?? size.aspectRatio;
  double damp(double offset) {
    final e = math.exp(-.056 * offset / side);
    return side * (1 - e) / (1 + e);
  }

  return Matrix4.identity()
    ..translateByDouble(damp(delta.dx), damp(delta.dy), 0, 1)
    ..scaleByDouble(
      scale + stretch * delta.dx * delta.dx * math.min(.97, ratio),
      scale + stretch * delta.dy * delta.dy * math.min(.97, 1 / ratio) / .6,
      1,
      1,
    );
}

/// Pointer feedback is independent of the tap recognizer. A drag moves the
/// surface but cannot move the hit target or activate a canceled action.
class _ButtonSurface extends StatefulWidget {
  const _ButtonSurface(this.surface, this.fill, this.child);
  final NexioButtonSurface surface;
  final Color fill;
  final Widget child;

  @override
  State<_ButtonSurface> createState() => _ButtonSurfaceState();
}

class _ButtonSurfaceState extends State<_ButtonSurface>
    with SingleTickerProviderStateMixin {
  late final response = AnimationController.unbounded(vsync: this);
  static final settle = SpringSimulation(
    SpringDescription.withDampingRatio(mass: 1, stiffness: 300, ratio: .5),
    1,
    0,
    0,
  );
  PointerDownEvent? down;
  Offset delta = Offset.zero, point = Offset.zero;
  Size bounds = Size.zero;
  bool get reduced => MediaQuery.disableAnimationsOf(context);

  void animate(double target) {
    if (reduced) {
      response.value = target;
      return;
    }
    response.animateWith(
      SpringSimulation(
        SpringDescription.withDampingRatio(
          mass: 1,
          stiffness: target == 1 ? 1755 : 246,
        ),
        response.value,
        target,
        response.velocity,
        tolerance: const Tolerance(distance: .002, velocity: .03),
        snapToEnd: true,
      ),
    );
  }

  void start(PointerDownEvent e) {
    if (down != null || e.buttons & kPrimaryButton == 0) return;
    down = e;
    bounds = context.size!;
    point = e.localPosition;
    delta = Offset.zero;
    // Show the first visible part of the spring even on a sub-frame tap.
    response.value = math.max(.15, response.value);
    animate(1);
  }

  void move(PointerMoveEvent e) {
    if (e.pointer != down?.pointer) return;
    setState(() {
      point = e.localPosition;
      delta = point - down!.localPosition;
    });
  }

  void end(PointerEvent e) {
    if (e.pointer != down?.pointer) return;
    down = null;
    animate(0);
  }

  @override
  void dispose() {
    response.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: start,
    onPointerMove: move,
    onPointerUp: end,
    onPointerCancel: end,
    child: AnimatedBuilder(
      animation: response,
      child: widget.child,
      builder: (context, child) {
        final progress = response.value.clamp(0.0, 1.0);
        final elapsed = response.lastElapsedDuration;
        final drag = down != null
            ? delta
            : elapsed == null
            ? Offset.zero
            : delta * settle.x(elapsed.inMicroseconds / 1e6);
        // The source spot expands from 100 to 500 physical pixels. It spreads
        // another 600 pixels while fading on release.
        final radius = down != null
            ? 100 + 400 * progress
            : 1100 - 600 * progress;
        final NexioButtonLight? light = progress == 0
            ? null
            : (
                position: Offset(
                  (point.dx / bounds.width).clamp(0.0, 1.0),
                  (point.dy / bounds.height).clamp(0.0, 1.0),
                ),
                radius:
                    radius /
                    (bounds.shortestSide *
                        MediaQuery.devicePixelRatioOf(context)),
                progress: progress,
              );
        return Transform(
          alignment: Alignment.center,
          transform: reduced
              ? Matrix4.identity()
              : _glassDrag(bounds, drag, progress, aspect: 1),
          child: widget.surface(context, widget.fill, light, child!),
        );
      },
    ),
  );
}
