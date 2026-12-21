// Flutter port of NexioUI's ProgressBar and conic light (Apache-2.0).
part of 'nexio_ui.dart';

/// A hairline when idle. A value between 0 and 1 reveals the active track.
class NexioProgressBar extends StatefulWidget {
  const NexioProgressBar({
    super.key,
    required this.progress,
    this.color,
    this.foreground,
    this.barHeight = 5,
    this.ruleHeight = .5,
  }) : assert(progress == null || progress >= 0 && progress <= 1),
       assert(ruleHeight > 0 && barHeight >= ruleHeight);

  final double? progress;
  final Color? color, foreground;
  final double barHeight, ruleHeight;

  @override
  State<NexioProgressBar> createState() => _ProgressState();
}

typedef _Light = ({double track, double alpha, double shape, double edge});

class _ProgressState extends State<NexioProgressBar>
    with SingleTickerProviderStateMixin {
  static const off = (track: 0.0, alpha: 0.0, shape: 0.0, edge: 0.0);
  static const on = (track: 1.0, alpha: 1.0, shape: 1.0, edge: 1.0);
  static final program = _loadProgram();
  static Future<ui.FragmentProgram> _loadProgram() async {
    const asset = 'shaders/conic_progress.frag';
    try {
      return await ui.FragmentProgram.fromAsset('packages/nexio_ui/$asset');
    } on Exception {
      // During the package's own tests the shader belongs to the root.
      return ui.FragmentProgram.fromAsset(asset);
    }
  }

  late final motion = AnimationController(vsync: this);
  ui.FragmentShader? shader;
  bool active = false;
  bool reduce = false;
  _Light start = off;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    reduce = MediaQuery.disableAnimationsOf(context);
    update();
  }

  @override
  void didUpdateWidget(NexioProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    update();
  }

  void update() {
    final show = widget.progress != null;
    if (show != active) {
      start = sample();
      active = show;
      if (active && shader == null) {
        program.then((p) {
          if (mounted && shader == null)
            setState(() => shader = p.fragmentShader());
        });
      }
      if (!reduce) {
        motion.duration = Duration(milliseconds: show ? 1350 : 720);
        motion.forward(from: 0);
      }
    }
    if (reduce) motion.stop();
  }

  _Light sample() {
    final end = active ? on : off;
    if (!motion.isAnimating) return end;
    final ms = motion.value * motion.duration!.inMilliseconds;
    // The three critically damped springs share a clock, including when
    // an interruption reverses the transition before it has settled.
    double spring(double from, double response) {
      final x = 2 * math.pi * ms / response;
      return ui.lerpDouble(active ? 1 : 0, from, (1 + x) * math.exp(-x))!;
    }

    final t = Curves.fastOutSlowIn.transform(
      (ms / (active ? 340 : 240)).clamp(0.0, 1.0),
    );
    return (
      track: ui.lerpDouble(start.track, end.track, t)!,
      alpha: spring(start.alpha, active ? 300 : 400),
      shape: spring(start.shape, active ? 900 : 400),
      edge: spring(start.edge, 500),
    );
  }

  @override
  void dispose() {
    motion.dispose();
    shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = widget.progress;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return Semantics(
      value: progress == null ? null : '${(progress * 100).floor()}%',
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: progress ?? 0),
        duration: reduce
            ? Duration.zero
            : Duration(milliseconds: active ? 1000 : 220),
        curve: active ? Curves.linear : Curves.fastOutSlowIn,
        builder: (context, value, _) => AnimatedBuilder(
          animation: motion,
          builder: (context, _) {
            final light = sample();
            final height = ui.lerpDouble(
              widget.ruleHeight,
              widget.barHeight,
              light.track,
            )!;
            final bleed = light.track > 0 ? 225 / dpr : 0.0;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                SizedBox(width: double.infinity, height: height),
                Positioned.fill(
                  top: -bleed,
                  bottom: -bleed,
                  child: CustomPaint(
                    painter: _ProgressPainter(
                      light,
                      value,
                      height,
                      dpr,
                      shader,
                      widget.color ?? theme.colorScheme.primary,
                      widget.foreground ??
                          NexioContentColors.of(context).actions,
                      theme.brightness == Brightness.dark,
                      Directionality.of(context) == TextDirection.rtl,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ProgressPainter extends CustomPainter {
  _ProgressPainter(
    this.light,
    this.value,
    this.height,
    this.dpr,
    this.shader,
    this.color,
    this.foreground,
    this.dark,
    this.rtl,
  );
  final _Light light;
  final double value, height, dpr;
  final ui.FragmentShader? shader;
  final Color color, foreground;
  final bool dark, rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final width = size.width;
    final mid = Offset(width / 2, y);
    final bounds = Rect.fromCenter(center: mid, width: width, height: height);
    if (light.track < 1) {
      canvas.drawRect(
        Rect.fromCenter(center: mid, width: width, height: math.min(1, height)),
        Paint()..color = foreground.withValues(alpha: .1 * (1 - light.track)),
      );
    }
    if (light.track <= .01) return;
    final radius = Radius.circular(height / 2);
    final track = RRect.fromRectAndRadius(bounds, radius);
    final rail = dark ? const Color(0x26ffffff) : const Color(0x14000000);
    canvas.drawRRect(
      track,
      Paint()..color = rail.withValues(alpha: rail.a * light.track),
    );
    if (value == 0) return;
    canvas.save();
    if (rtl) {
      canvas.translate(width, 0);
      canvas.scale(-1, 1);
    }
    final head = width * value;
    final right = head + height / 2;
    final left = head - math.min(width * .2, head) - height / 2;
    RRect fill(double start) => RRect.fromLTRBAndCorners(
      start,
      bounds.top,
      right,
      bounds.bottom,
      topLeft: radius,
      topRight: radius,
      bottomLeft: radius,
      bottomRight: radius,
    );
    canvas.save();
    canvas.clipRRect(track);
    canvas.drawRRect(
      fill(-height / 2),
      Paint()..color = color.withValues(alpha: color.a * light.track),
    );
    final white = Color.lerp(color, Colors.white, .98)!;
    canvas.drawRRect(
      fill(left),
      Paint()
        ..shader = ui.Gradient.linear(Offset(left, y), Offset(right, y), [
          white.withValues(alpha: 0),
          white.withValues(alpha: light.edge),
        ]),
    );
    canvas.restore();
    final glow = shader;
    if (glow != null && light.alpha > 0) {
      final reach = value > .2 ? 1.0 : value / .21;
      final radius = 500 / dpr;
      glow
        ..setFloat(0, head)
        ..setFloat(1, y)
        ..setFloat(2, color.r)
        ..setFloat(3, color.g)
        ..setFloat(4, color.b)
        ..setFloat(5, radius)
        ..setFloat(6, light.shape)
        ..setFloat(7, light.alpha)
        ..setFloat(8, reach);
      // Nothing outside the two cones can contribute a visible pixel.
      final area = Rect.fromLTRB(
        math.max(0, head - .6 * radius * reach),
        0,
        head,
        size.height,
      );
      final paint = Paint()..shader = glow;
      if (!dark) {
        canvas.save();
        canvas.clipRect(bounds, clipOp: ui.ClipOp.difference);
        canvas.drawRect(
          area,
          paint..color = Colors.white.withValues(alpha: light.alpha * .24),
        );
        canvas.restore();
        canvas.clipRect(bounds);
        paint.color = Colors.white;
      }
      canvas.drawRect(
        area,
        paint..blendMode = dark ? BlendMode.screen : BlendMode.softLight,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ProgressPainter old) =>
      light != old.light ||
      value != old.value ||
      height != old.height ||
      dpr != old.dpr ||
      shader != old.shader ||
      color != old.color ||
      foreground != old.foreground ||
      dark != old.dark ||
      rtl != old.rtl;
}
