part of 'soft_glass.dart';

/// SoftGlass fades the neck over the last tenth of the reach. Nested
/// controls and unrelated overlays must never melt into a larger surface.
double _softness(Rect a, Rect b, double reach) {
  if (reach <= 0 || a.isEmpty || b.isEmpty) return 0;
  final gap = math.max(
    (a.center.dx - b.center.dx).abs() - (a.width + b.width) / 2,
    (a.center.dy - b.center.dy).abs() - (a.height + b.height) / 2,
  );
  if (gap < 0 || gap >= reach) return 0;
  final t = (gap / reach * 10 - 9).clamp(0.0, 1.0);
  return reach * 2 * (1 - t * t * (3 - 2 * t));
}

/// Places the join above two neighboring glass capsules in a Stack. Both
/// rectangles and their colors are in the parent Stack's coordinate space.
class GlassMelt extends StatefulWidget {
  const GlassMelt({
    super.key,
    required this.first,
    required this.second,
    required this.firstTint,
    required this.secondTint,
    this.reach = 8,
  }) : assert(reach >= 0);
  final Rect first, second;
  final Color firstTint, secondTint;
  final double reach;

  static ui.FragmentProgram? _ready;
  static Future<ui.FragmentProgram?>? _program;
  static Future<ui.FragmentProgram?> preload() => _program ??= _load();
  static Future<ui.FragmentProgram?> _load() async {
    try {
      return _ready = await _programFromAsset('melt.frag');
    } catch (error) {
      debugPrint('SoftGlass: using separate surfaces ($error)');
      return null;
    }
  }

  @override
  State<GlassMelt> createState() => _MeltState();
}

class _MeltState extends State<GlassMelt> {
  ui.FragmentShader? shader;
  @override
  void initState() {
    super.initState();
    final ready = GlassMelt._ready;
    if (ready != null) {
      shader = ready.fragmentShader();
      return;
    }
    GlassMelt.preload().then((program) {
      if (mounted && program != null)
        setState(() => shader = program.fragmentShader());
    });
  }

  @override
  void dispose() {
    shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.first, b = widget.second;
    final k = _softness(a, b, widget.reach);
    final overlap = a.inflate(widget.reach).intersect(b.inflate(widget.reach));
    final effect = shader;
    if (k < .01 || overlap.isEmpty || effect == null) {
      return const Positioned(width: 0, height: 0, child: SizedBox.shrink());
    }
    return Positioned.fromRect(
      rect: overlap,
      child: IgnorePointer(
        child: CustomPaint(
          painter: _MeltPainter(
            effect,
            a.shift(-overlap.topLeft),
            b.shift(-overlap.topLeft),
            widget.firstTint,
            widget.secondTint,
            k,
          ),
        ),
      ),
    );
  }
}

class _MeltPainter extends CustomPainter {
  const _MeltPainter(
    this.effect,
    this.a,
    this.b,
    this.first,
    this.second,
    this.softness,
  );
  final ui.FragmentShader effect;
  final Rect a, b;
  final Color first, second;
  final double softness;
  @override
  void paint(Canvas canvas, Size size) {
    var index = 0;
    for (final box in [a, b]) {
      effect
        ..setFloat(index++, box.center.dx)
        ..setFloat(index++, box.center.dy)
        ..setFloat(index++, box.width / 2)
        ..setFloat(index++, box.height / 2);
    }
    for (final tint in [first, second]) {
      effect
        ..setFloat(index++, tint.r)
        ..setFloat(index++, tint.g)
        ..setFloat(index++, tint.b)
        ..setFloat(index++, tint.a);
    }
    effect.setFloat(index, softness);
    canvas.drawRect(Offset.zero & size, Paint()..shader = effect);
  }

  @override
  bool shouldRepaint(_MeltPainter old) =>
      a != old.a ||
      b != old.b ||
      first != old.first ||
      second != old.second ||
      softness != old.softness ||
      effect != old.effect;
}
