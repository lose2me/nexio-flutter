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

  /// Original NexioUI full-screen preset with independent four-light
  /// palettes for each of the three color stages.
  factory NexioFlowBackground.os3({
    Key? key,
    required ValueListenable<double> seconds,
    required bool dark,
    required bool tablet,
    Color? base,
  }) {
    final palette = switch ((tablet, dark)) {
      (false, false) => const [
        Color(0xffffe6f0),
        Color(0xffffd6e3),
        Color(0xfff7bad1),
        Color(0xffa3a6fa),
        Color(0xff94bdff),
        Color(0xffffe6ed),
        Color(0xffbdc2ff),
        Color(0xfff7c4d6),
        Color(0xfffadbe6),
        Color(0xff99bafa),
        Color(0xffebedff),
        Color(0xff8fb0ff),
      ],
      (false, true) => const [
        Color(0x66330fe0),
        Color(0x804d248c),
        Color(0x8000a3f5),
        Color(0x661c29d4),
        Color(0x801226c9),
        Color(0x809e36ab),
        Color(0x800f40d6),
        Color(0x800033c7),
        Color(0x66944dbd),
        Color(0x80452e99),
        Color(0x80a8429e),
        Color(0x991f29b3),
      ],
      (true, false) => const [
        Color(0xfffcc4db),
        Color(0xffbdc2ff),
        Color(0xffb8bdff),
        Color(0xfffac2cc),
        Color(0xffa8bfff),
        Color(0xffffdbe8),
        Color(0xffbdc2ff),
        Color(0xfff7c4d6),
        Color(0xfff7c9d9),
        Color(0xffa6adfa),
        Color(0xffa8c4ff),
        Color(0xffb8bafa),
      ],
      (true, true) => const [
        Color(0x66a8429e),
        Color(0x800f40d6),
        Color(0x8000a3f5),
        Color(0x80242e8c),
        Color(0x801226c9),
        Color(0x801c29d4),
        Color(0x800f40d6),
        Color(0x80a8429e),
        Color(0x80944dbd),
        Color(0x801c29d4),
        Color(0x80a8429e),
        Color(0x99452e99),
      ],
    };
    return NexioFlowBackground(
      key: key,
      seconds: seconds,
      base: base,
      colors: palette,
      motion: NexioFlowMotion(
        points: const [(.8, .2, 1), (.8, .9, 1), (.2, .9, 1), (.2, .2, 1)],
        period: tablet
            ? 7
            : dark
            ? 8
            : 5,
        light: dark ? 0 : .1,
        desaturate: !dark
            ? .2
            : tablet
            ? 0
            : .17,
        drift: dark && !tablet ? .4 : .2,
        speed: 1,
      ),
    );
  }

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
    assert(widget.colors.length == 6 || widget.colors.length == 12);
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
    final colors = layer.colors;
    final stride = colors.length == 12 ? 2 : 1;
    final start = _stages[stage] * stride;
    final end = _stages[(stage + 1) % 4] * stride;
    for (var i = 0; i < 4; i++) {
      final (px, py, r) = motion.points[i];
      final x = px + math.sin(t + py) * motion.drift;
      final y = py + math.cos(t + x) * motion.drift;
      fx
        ..setFloat(6 + 3 * i, x)
        ..setFloat(7 + 3 * i, y)
        ..setFloat(8 + 3 * i, r);
      final a = colors[(start + i) % colors.length];
      final b = colors[(end + i) % colors.length];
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
