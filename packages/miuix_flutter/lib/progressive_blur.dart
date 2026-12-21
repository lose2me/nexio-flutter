part of 'miuix_flutter.dart';

enum ProgressiveBlurStyle {
  linear,

  /// A smoothly varying Gaussian blur with a flat slope at both edges.
  coui,

  /// Golden-angle disc sampling. The maximum radius is twice [ProgressiveBlur.sigma].
  radial,
}

/// A fading backdrop for sticky headers. Each clipped band samples its own
/// part of the page, with sigma increasing toward the opaque edge.
class ProgressiveBlur extends StatelessWidget {
  const ProgressiveBlur({
    super.key,
    this.sigma = 16,
    this.style = ProgressiveBlurStyle.linear,
    this.bands = 6,
    this.tintOpacity = .86,
    this.reverse = false,
    this.color,
    this.child,
  }) : assert(bands > 0 && bands <= 32),
       assert(tintOpacity >= 0 && tintOpacity <= 1),
       assert(sigma >= 0);
  final double sigma;
  final ProgressiveBlurStyle style;
  final double tintOpacity;
  final int bands;
  final bool reverse;
  final Color? color;
  final Widget? child;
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
      return await ui.FragmentProgram.fromAsset(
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
      final t = (reverse ? bands - 1 - i : i) / bands;
      if (style == ProgressiveBlurStyle.linear) return 1 - t;
      final u = 1 - (t + .5 / bands);
      return u * u * (3 - 2 * u);
    }

    return Column(
      children: [
        for (int i = 0; i < bands; i++)
          Expanded(child: _BlurBand(sigma * amount(i))),
      ],
    );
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
  @override
  void initState() {
    super.initState();
    ProgressiveBlur.preload(style: widget.blur.style).then((program) {
      if (program != null && mounted) {
        setState(() {
          firstPass = program.fragmentShader();
          secondPass = program.fragmentShader();
        });
      }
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
    final density = MediaQuery.devicePixelRatioOf(context);
    ui.ImageFilter pass(ui.FragmentShader shader, double dx, double dy) {
      shader
        ..setFloat(2, dx)
        ..setFloat(3, dy)
        ..setFloat(4, effect.sigma * density)
        ..setFloat(5, effect.reverse ? 1 : 0);
      return ui.ImageFilter.shader(shader);
    }

    // Isolate the input before the first variable-radius pass. In
    // particular GLES can skip a zero-sigma pass and supply empty input.
    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: .05,
          sigmaY: .05,
          tileMode: TileMode.clamp,
        ),
        child: BackdropFilter(
          filter: ui.ImageFilter.compose(
            outer: pass(y, 0, 1),
            inner: pass(x, 1, 0),
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}
