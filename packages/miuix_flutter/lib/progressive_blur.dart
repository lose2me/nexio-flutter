part of 'miuix_flutter.dart';

enum ProgressiveBlurStyle {
  linear,

  /// A smoothly varying Gaussian blur with a flat slope at both edges.
  coui,

  /// Golden-angle disc sampling. The maximum radius is twice [ProgressiveBlur.sigma].
  radial,
}

/// A fading backdrop for sticky headers. Shader filters vary the blur across
/// a single capture. Other renderers approximate the same curve with bands.
class ProgressiveBlur extends StatelessWidget {
  const ProgressiveBlur({
    super.key,
    this.sigma = 16,
    this.style = ProgressiveBlurStyle.linear,
    this.bands = 6,
    this.tintOpacity = .86,
    this.fadeStart = 0,
    this.reverse = false,
    this.color,
    this.child,
  }) : assert(bands > 0 && bands <= 32),
       assert(tintOpacity >= 0 && tintOpacity <= 1),
       assert(fadeStart >= 0 && fadeStart < 1),
       assert(sigma >= 0);
  final double sigma;
  final ProgressiveBlurStyle style;
  final double tintOpacity;
  final int bands;

  /// Fraction of the strip at full strength before blur and tint fade out.
  /// Measured from the bottom when [reverse] is true.
  final double fadeStart;
  final bool reverse;
  final Color? color;
  final Widget? child;
  static final _ready = <ProgressiveBlurStyle, ui.FragmentProgram>{};
  static final _programs =
      <ProgressiveBlurStyle, Future<ui.FragmentProgram?>>{};
  static Future<ui.FragmentProgram?> preload({
    ProgressiveBlurStyle style = ProgressiveBlurStyle.coui,
  }) => _programs.putIfAbsent(style, () => _load(style));
  static Future<ui.FragmentProgram?> _load(ProgressiveBlurStyle style) async {
    if (style == ProgressiveBlurStyle.linear) return null;
    final shader = style == ProgressiveBlurStyle.coui
        ? 'gradient_blur'
        : 'radial_blur';
    if (!ui.ImageFilter.isShaderFilterSupported) return null;
    try {
      return _ready[style] = await ui.FragmentProgram.fromAsset(
        'packages/miuix_flutter/shaders/$shader.frag',
      );
    } catch (_) {
      // The banded renderer is available even when effects cannot be compiled.
      return null;
    }
  }

  // Match the variable-radius curve on renderers without shader filters.
  Widget _bands() {
    double amount(int i) {
      final index = reverse ? bands - 1 - i : i;
      final linear = style == ProgressiveBlurStyle.linear;
      final t = (index + (linear ? 0 : .5)) / bands;
      final u = ((1 - t) / (1 - fadeStart)).clamp(0.0, 1.0);
      return linear ? u : u * u * (3 - 2 * u);
    }

    // Adjacent bands on the plateau share one backdrop read.
    final strips = <Widget>[];
    for (int i = 0; i < bands;) {
      final value = amount(i);
      int end = i + 1;
      while (end < bands && amount(end) == value) {
        end++;
      }
      strips.add(Expanded(flex: end - i, child: _BlurBand(sigma * value)));
      i = end;
    }
    return Column(children: strips);
  }

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).scaffoldBackgroundColor;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: sigma == 0
                ? const SizedBox.expand()
                : style == ProgressiveBlurStyle.linear
                ? _bands()
                : _BlurPasses(this, key: ValueKey(style)),
          ),
        ),
        if (tintOpacity > 0)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: reverse
                        ? Alignment.bottomCenter
                        : Alignment.topCenter,
                    end: reverse ? Alignment.topCenter : Alignment.bottomCenter,
                    stops: [fadeStart, 1],
                    colors: [
                      c.withValues(alpha: tintOpacity),
                      c.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        child ?? const SizedBox.expand(),
      ],
    );
  }
}

class _BlurBand extends StatelessWidget {
  const _BlurBand(this.sigma);
  final double sigma;
  @override
  Widget build(BuildContext context) => sigma == 0
      ? const SizedBox.expand()
      : ClipRect(
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
            child: const SizedBox.expand(),
          ),
        );
}

class _BlurPasses extends StatefulWidget {
  const _BlurPasses(this.blur, {required super.key});
  final ProgressiveBlur blur;
  @override
  State<_BlurPasses> createState() => _BlurState();
}

class _BlurState extends State<_BlurPasses> {
  ui.FragmentShader? firstPass, secondPass;

  void _bind(ui.FragmentProgram program) {
    firstPass = program.fragmentShader();
    secondPass = program.fragmentShader();
  }

  @override
  void initState() {
    super.initState();
    final style = widget.blur.style;
    // Avoid a frame of banded filters when a page opens after preload.
    final ready = ProgressiveBlur._ready[style];
    if (ready != null) {
      _bind(ready);
      return;
    }
    ProgressiveBlur.preload(style: style).then((program) {
      if (program != null && mounted) setState(() => _bind(program));
    });
  }

  @override
  void dispose() {
    firstPass?.dispose();
    secondPass?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effect = widget.blur;
    final x = firstPass, y = secondPass;
    if (x == null || y == null) return effect._bands();
    return ClipRect(
      child: BackdropFilter(
        filterConfig: _GradientPasses(
          x,
          y,
          effect,
          MediaQuery.devicePixelRatioOf(context),
          context,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

// The shader's size uniform describes the input texture, which can be the
// entire backing surface. Resolve the visible panel in the paint coordinate
// space used by the filter, including headers inset from the top of a pane.
class _GradientPasses implements ImageFilterConfig {
  _GradientPasses(this.x, this.y, this.effect, this.density, this.target)
    : view = View.of(target);
  final ui.FragmentShader x, y;
  final ProgressiveBlur effect;
  final double density;
  final BuildContext target;
  final ui.FlutterView view;

  @override
  ui.ImageFilter? get filter => null;
  @override
  String get debugShortDescription => 'ProgressiveBlur';

  @override
  ui.ImageFilter resolve(ImageFilterContext context) {
    final bounds = context.bounds;
    final origin = (target.findRenderObject()! as RenderBox).localToGlobal(
      Offset.zero,
    );
    ui.ImageFilter pass(ui.FragmentShader shader, double dx, double dy) {
      shader
        ..setFloat(2, dx)
        ..setFloat(3, dy)
        ..setFloat(4, effect.sigma * density)
        ..setFloat(5, effect.reverse ? 1 : 0)
        ..setFloat(6, effect.fadeStart)
        ..setFloat(7, bounds.left * density)
        ..setFloat(8, bounds.top * density)
        ..setFloat(9, bounds.width * density)
        ..setFloat(10, bounds.height * density)
        ..setFloat(11, origin.dx * density)
        ..setFloat(12, origin.dy * density)
        ..setFloat(13, view.physicalSize.width)
        ..setFloat(14, view.physicalSize.height);
      return ui.ImageFilter.shader(shader);
    }

    // Capture the backdrop once. A nonzero subpixel blur keeps GLES from
    // eliding the input texture before the two variable-radius passes.
    return ui.ImageFilter.compose(
      outer: ui.ImageFilter.compose(outer: pass(y, 0, 1), inner: pass(x, 1, 0)),
      inner: ui.ImageFilter.blur(
        sigmaX: .05,
        sigmaY: .05,
        tileMode: TileMode.clamp,
      ),
    );
  }
}
