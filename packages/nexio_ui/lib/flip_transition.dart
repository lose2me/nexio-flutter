// Adapted from NexioUI ArcBend and NexioSchedule UpdateChangelogMorphLayer.
part of 'nexio_ui.dart';

/// Flips a card about its horizontal axis while its other face expands into
/// a full page. [anchor] is in route coordinates. The caller owns [front].
/// A linear route animation drives the separate rotation and growth curves.
class NexioFlipTransition extends StatefulWidget {
  const NexioFlipTransition({
    super.key,
    required this.animation,
    required this.anchor,
    required this.front,
    required this.child,
  });

  static const openDuration = Duration(milliseconds: 720);
  static const closeDuration = Duration(milliseconds: 540);
  final Animation<double> animation;
  final Rect anchor;
  final ui.Image front;
  final Widget child;

  @override
  State<NexioFlipTransition> createState() => _FlipState();
}

class _FlipState extends State<NexioFlipTransition> {
  final snapshots = SnapshotController();
  late final painter = _FlipPainter(widget);
  @override
  void initState() {
    super.initState();
    _connect();
  }

  void _connect() {
    widget.animation.addStatusListener(_status);
    widget.animation.addListener(painter.tick);
    _status(widget.animation.status);
  }

  void _disconnect(Animation<double> animation) {
    animation.removeStatusListener(_status);
    animation.removeListener(painter.tick);
  }

  void _status(AnimationStatus status) {
    if (status == AnimationStatus.reverse)
      painter.turn = widget.animation.value;
    snapshots.allowSnapshotting = status.isAnimating;
  }

  @override
  void didUpdateWidget(NexioFlipTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    painter.layer = widget;
    if (widget.animation != oldWidget.animation) {
      _disconnect(oldWidget.animation);
      _connect();
    } else if (widget.anchor != oldWidget.anchor ||
        widget.front != oldWidget.front) {
      painter.tick();
    }
  }

  @override
  void dispose() {
    _disconnect(widget.animation);
    snapshots.dispose();
    painter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: snapshots,
    child: SnapshotWidget(
      controller: snapshots,
      mode: SnapshotMode.permissive,
      autoresize: true,
      painter: painter,
      child: widget.child,
    ),
    builder: (context, child) =>
        IgnorePointer(ignoring: snapshots.allowSnapshotting, child: child),
  );
}

class _FlipPainter extends SnapshotPainter {
  _FlipPainter(this.layer);
  NexioFlipTransition layer;
  double turn = 1;
  void tick() => notifyListeners();

  @override
  bool shouldRepaint(covariant _FlipPainter old) => old != this;

  @override
  void paint(
    PaintingContext context,
    Offset offset,
    Size size,
    PaintingContextCallback painter,
  ) => painter(context, offset);

  // One texture strip per face keeps a 3D bend on renderers without
  // runtime image filters. Texture coordinates refer to physical pixels.
  static const strips = 48;
  final positions = Float32List(4 * (strips + 1));
  final uv = Float32List(4 * (strips + 1));

  @override
  void paintSnapshot(
    PaintingContext context,
    Offset offset,
    Size size,
    ui.Image image,
    Size sourceSize,
    double pixelRatio,
  ) {
    final a = layer.animation;
    final closing = a.status == AnimationStatus.reverse;
    final start = closing ? turn : a.value;
    double phase(double openMs, double closeMs) {
      final open = _opening((start * 720 / openMs).clamp(0.0, 1.0));
      if (!closing || start <= 0) return open;
      final remaining = (1 - (1 - a.value / start) * 540 / closeMs).clamp(
        0.0,
        1.0,
      );
      return open * remaining * remaining * remaining;
    }

    final p = phase(600, 460);
    final front = p <= .5;
    final t = ((phase(720, 540) - .4) / .6).clamp(0.0, 1.0);
    final grow = front ? 0.0 : t * t * (3 - 2 * t);
    final bend = math.sin(math.pi * p);
    final rect = Rect.lerp(layer.anchor, Offset.zero & size, grow)!;
    final center =
        offset + rect.center + Offset(0, layer.anchor.height * .5 * bend);
    final angle = math.pi * (front ? p : p - 1);
    final cos = math.cos(angle);
    final sin = math.sin(angle);
    final face = front ? layer.front : image;
    final visible = front
        ? 1.0
        : (rect.height * size.width / (rect.width * size.height)).clamp(
            0.0,
            1.0,
          );
    for (var row = 0; row <= strips; row++) {
      final v = row / strips;
      final y = (v - .5) * rect.height;
      final depth = 1 / (1 - y * sin / 2880);
      final factor = front
          ? 1 + .35 * bend * (2 * v * v - 1)
          : math.max(
              .2,
              1 -
                  (220 * bend * v * v * v * visible * visible * visible) /
                      size.width,
            );
      final half = rect.width * .5 * depth * factor;
      final i = 4 * row;
      positions[i] = center.dx - half;
      positions[i + 2] = center.dx + half;
      positions[i + 1] = positions[i + 3] = center.dy + y * cos * depth;
      uv[i] = 0;
      uv[i + 2] = face.width.toDouble();
      uv[i + 1] = uv[i + 3] = v * face.height * visible;
    }
    final mesh = ui.Vertices.raw(
      ui.VertexMode.triangleStrip,
      positions,
      textureCoordinates: uv,
    );
    final shader = ui.ImageShader(
      face,
      TileMode.clamp,
      TileMode.clamp,
      Matrix4.identity().storage,
      filterQuality: FilterQuality.low,
    );
    final canvas = context.canvas;
    canvas.save();
    if (front) {
      canvas.clipRect(
        Rect.fromLTRB(
          center.dx - rect.width / 2 - 24,
          offset.dy,
          center.dx + rect.width / 2 + 24,
          offset.dy + size.height,
        ),
      );
    } else if (grow < 1) {
      canvas.clipRRect(
        RRect.fromLTRBR(
          center.dx - rect.width / 2,
          positions[1],
          center.dx + rect.width / 2,
          positions.last,
          Radius.circular(20 * (1 - grow)),
        ),
      );
    }
    canvas.drawVertices(mesh, BlendMode.srcOver, Paint()..shader = shader);
    canvas.restore();
    mesh.dispose();
    shader.dispose();
  }
}
