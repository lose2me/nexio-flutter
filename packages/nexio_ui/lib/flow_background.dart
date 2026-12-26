// Adapted from NexioUI's BgEffectBackground and BgEffectPainter (Apache-2.0).
part of 'nexio_ui.dart';

/// Four moving lights over a six-color palette. Each point is (x, y, radius)
/// in the normalized field, with y increasing toward the top of the screen.
class NexioFlowMotion {
  const NexioFlowMotion({
    this.points = const [
      (.1, .2, 1.1),
      (.9, .32, 1.0),
      (.3, .88, 1.05),
      (.82, .92, 1.0),
    ],
    this.period = 18,
    this.light = .07,
    this.desaturate = .22,
    this.drift = .16,
    this.speed = .24,
  }) : assert(period > 0);

  final List<(double, double, double)> points;
  final double period, light, desaturate, drift, speed;
}

/// The caller owns [seconds]. A shared clock lets a screen pause the
/// background and foreground effects together without rebuilding either.
class NexioFlowBackground extends StatefulWidget {
  const NexioFlowBackground({
    super.key,
    required this.colors,
    required this.seconds,
    this.motion = const NexioFlowMotion(),
    this.speed = 1,
    this.base,
  });

  final List<Color> colors;
  final ValueListenable<double> seconds;
  final NexioFlowMotion motion;
  final double speed;
  final Color? base;

  @override
  State<NexioFlowBackground> createState() => _FlowState();
}

class _FlowState extends State<NexioFlowBackground> {
  static final program = _nexioProgram('flow.frag');
  ui.FragmentShader? shader;

  @override
  void initState() {
    super.initState();
    program.then((p) {
      if (mounted) setState(() => shader = p.fragmentShader());
    });
  }

  @override
  void dispose() {
    shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    assert(widget.colors.length == 6);
    assert(widget.motion.points.length == 4);
    final still =
        MediaQuery.disableAnimationsOf(c) || !TickerMode.valuesOf(c).enabled;
    return RepaintBoundary(
      child: ColoredBox(
        color: widget.base ?? Theme.of(c).colorScheme.surface,
        child: CustomPaint(
          size: Size.infinite,
          willChange: !still,
          painter: _FlowPainter(
            widget,
            shader,
            MediaQuery.devicePixelRatioOf(c),
            still,
          ),
        ),
      ),
    );
  }
}

class _FlowPainter extends CustomPainter {
  _FlowPainter(this.layer, this.shader, this.dpr, this.still)
    : super(repaint: still ? null : layer.seconds);

  final NexioFlowBackground layer;
  final ui.FragmentShader? shader;
  final double dpr;
  final bool still;
  static const _stages = [2, 0, 2, 4];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final fx = shader;
    if (fx == null) {
      canvas.drawRect(rect, Paint()..color = layer.colors[2]);
      return;
    }
    final motion = layer.motion;
    final seconds = layer.seconds.value;
    final t = seconds * motion.speed * layer.speed;
    fx
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, t)
      ..setFloat(3, motion.light)
      ..setFloat(4, motion.desaturate)
      ..setFloat(5, dpr);
    // Wait for half a period, then settle toward the next color set.
    final cycle = motion.period / 2 + 1.5;
    final stage = (seconds ~/ cycle) % 4;
    final u = math.max(0.0, seconds % cycle - motion.period / 2);
    final f =
        1 -
        math.exp(-5.32 * u) * (math.cos(2.58 * u) + 2.06 * math.sin(2.58 * u));
    for (var i = 0; i < 4; i++) {
      final (px, py, r) = motion.points[i];
      final x = px + math.sin(t + py) * motion.drift;
      final y = py + math.cos(t + x) * motion.drift;
      fx
        ..setFloat(6 + 3 * i, x)
        ..setFloat(7 + 3 * i, y)
        ..setFloat(8 + 3 * i, r);
      final a = layer.colors[(_stages[stage] + i) % 6];
      final b = layer.colors[(_stages[(stage + 1) % 4] + i) % 6];
      final color = f == 0 ? a : Color.lerp(a, b, f)!;
      fx
        ..setFloat(18 + 4 * i, color.r)
        ..setFloat(19 + 4 * i, color.g)
        ..setFloat(20 + 4 * i, color.b)
        ..setFloat(21 + 4 * i, color.a);
    }
    canvas.drawRect(rect, Paint()..shader = fx);
  }

  @override
  bool shouldRepaint(_FlowPainter old) =>
      old.layer != layer ||
      old.shader != shader ||
      old.dpr != dpr ||
      old.still != still;
}
