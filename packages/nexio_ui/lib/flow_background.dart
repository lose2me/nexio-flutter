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

// Programs are shared across screens. Each layer owns a different shader
// because the uniforms depend on its position and size.
abstract class _FlowLayer<T extends StatefulWidget> extends State<T> {
  _FlowLayer(this._program);
  final Future<ui.FragmentProgram> _program;
  ui.FragmentShader? shader;

  @override
  void initState() {
    super.initState();
    _program.then((p) {
      if (mounted) setState(() => shader = p.fragmentShader());
    });
  }

  @override
  void dispose() {
    shader?.dispose();
    super.dispose();
  }

  bool get still =>
      MediaQuery.disableAnimationsOf(context) ||
      !TickerMode.valuesOf(context).enabled;
}

class _FlowState extends _FlowLayer<NexioFlowBackground> {
  _FlowState() : super(program);
  static final program = _nexioProgram('flow.frag');

  @override
  Widget build(BuildContext c) {
    assert(widget.colors.length == 6 || widget.colors.length == 12);
    assert(widget.motion.points.length == 4);
    final paused = still;
    return RepaintBoundary(
      child: ColoredBox(
        color: widget.base ?? Theme.of(c).colorScheme.surface,
        child: CustomPaint(
          size: Size.infinite,
          willChange: !paused,
          painter: _FlowPainter(
            widget,
            shader,
            MediaQuery.devicePixelRatioOf(c),
            paused,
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
    bind(fx, layer, size, dpr);
    canvas.drawRect(rect, Paint()..shader = fx);
  }

  // Keep the palette interpolation and positions identical on both passes.
  static void bind(
    ui.FragmentShader fx,
    NexioFlowBackground layer,
    Size size,
    double dpr,
  ) {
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
  }

  @override
  bool shouldRepaint(_FlowPainter old) =>
      old.layer != layer ||
      old.shader != shader ||
      old.dpr != dpr ||
      old.still != still;
}

/// Masks a child with a high-contrast tint from a [NexioFlowBackground].
/// [topCenter] locates the child in the same logical coordinates as [viewport].
/// Only the mask area is shaded. No screenshot of the background is needed.
class NexioFlowInk extends StatefulWidget {
  const NexioFlowInk({
    super.key,
    required this.background,
    required this.viewport,
    required this.topCenter,
    required this.dark,
    required this.child,
  });

  final NexioFlowBackground background;
  final Size viewport;
  final Offset topCenter;
  final bool dark;
  final Widget child;

  @override
  State<NexioFlowInk> createState() => _InkState();
}

class _InkState extends _FlowLayer<NexioFlowInk> {
  _InkState() : super(program);
  static final program = _nexioProgram('flow_ink.frag');

  @override
  Widget build(BuildContext context) {
    final fx = shader;
    if (fx == null || widget.viewport.isEmpty) return widget.child;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final layer = widget.background;
    final base = layer.base ?? Theme.of(context).colorScheme.surface;
    Widget mask(BuildContext context, Widget? child) => ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) {
        _FlowPainter.bind(fx, layer, widget.viewport, dpr);
        return fx
          ..setFloat(34, widget.topCenter.dx - bounds.width / 2)
          ..setFloat(35, widget.topCenter.dy)
          ..setFloat(36, widget.dark ? 1 : 0)
          ..setFloat(37, base.r)
          ..setFloat(38, base.g)
          ..setFloat(39, base.b);
      },
      child: child,
    );
    return RepaintBoundary(
      child: ListenableBuilder(
        listenable: still ? kAlwaysDismissedAnimation : layer.seconds,
        builder: mask,
        child: widget.child,
      ),
    );
  }
}
