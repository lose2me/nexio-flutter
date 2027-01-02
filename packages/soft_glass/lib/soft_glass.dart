// Dart implementation of SoftGlass surfaces. See NOTICE for attribution.
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
// Keep the same Material types on Flutter OH 3.44 and newer Flutter SDKs.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

part 'control_shadow.dart';
part 'glass_bud.dart';
part 'glass_backdrop.dart';
part 'glass_pyramid.dart';
part 'glass_melt.dart';

// Packages are namespaced in app bundles. Running this package's own
// tests or example as the root uses the local shader directory.
Future<ui.FragmentProgram> _programFromAsset(String asset) async {
  try {
    return await ui.FragmentProgram.fromAsset(
      'packages/soft_glass/shaders/$asset',
    );
  } on Exception {
    return ui.FragmentProgram.fromAsset('shaders/$asset');
  }
}

enum GlassMaterial {
  soft,
  frost,
  solid,
  liquid;

  bool get refracts => this == soft || this == liquid;

  /// The liquid preset uses 4/8/12/20 dp for the usual 6/12/16/24 dp
  /// floating surfaces. A card keeps the wallpaper's explicit blur.
  double blurFor(double radius) => switch (this) {
    solid => 0,
    liquid => radius - math.min(4.0, radius / 3),
    _ => radius,
  };
}

/// Live controls use a broader bevel on the bar than on an icon button.
enum GlassControl {
  button(60),

  /// Wide action with a short shadow in the control's tint.
  action(60),
  bar(75),

  /// A toolbar button casts its shadow evenly around the lens.
  toolbar(60),

  /// A centered toolbar button that expands into a wide menu.
  menu(75);

  const GlassControl(this._width);
  final double _width;

  Color _tint(bool dark, bool solid) {
    if (solid) return dark ? const Color(0xFF242424) : const Color(0xFFFAFAFA);
    if (!dark) return Colors.white.withValues(alpha: .55);
    final base = this == bar
        ? const Color(0xFF222222)
        : const Color(0xFF181818);
    return base.withValues(alpha: .45);
  }
}

/// Keeps live lenses aligned during a parent transform, even when a repaint
/// boundary retains the page. Only surfaces using a view-space shader listen.
class GlassMotion extends InheritedNotifier<Listenable> {
  const GlassMotion({
    super.key,
    required Listenable motion,
    required super.child,
  }) : super(notifier: motion);
}

/// Samples the actual layer behind the child. Shaders are shared by program,
/// never by instance: two surfaces may have different optical parameters.
class SoftGlass extends StatefulWidget {
  const SoftGlass({
    super.key,
    required this.child,
    this.radius = 26,
    double? blur,
    this.refraction = 8,
    this.edgeThickness = 1,
    this.rim = true,
    this.card = false,
    this.control,
    this.menuProgress = 1,
    this.tint,
    this.backdropGroupKey,
    this.useSharedBackdrop = false,
    this.shadow = true,
    this.material = GlassMaterial.soft,
    this.trackPointer = true,
    this.pressLight,
    this.roundBottom = true,
  }) : blur = blur ?? (control == null ? 12 : 6),
       assert(control == null || (!card && !useSharedBackdrop)),
       assert(menuProgress >= 0 && menuProgress <= 1),
       assert(radius >= 0),
       assert(blur == null || blur >= 0),
       assert(refraction >= 0),
       assert(edgeThickness > 0);
  final Widget child;
  final double radius, blur, refraction;

  /// Share a live input texture with another filter. Overlapping surfaces
  /// using this key both sample the scene beneath the first one.
  final BackdropKey? backdropGroupKey;

  /// Scales the refraction band independently of the depth of the lens.
  final double edgeThickness;

  /// Cards retain a painted edge even without refraction. Floating controls
  /// only draw this highlight for the soft and liquid presets.
  final bool rim;

  /// Cards use a shorter lens, a softer rim and an explicit background blur.
  final bool card;

  /// Live floating button or bar. The default blur radius is 6 dp, reduced
  /// to 4 dp for liquid glass. [tint] overrides the final material fill.
  final GlassControl? control;

  /// [GlassControl.menu] opens in eight blur steps. Halfway through the
  /// animation the button's narrow bevel becomes the panel's wider one.
  final double menuProgress;

  double get effectiveBlur {
    if (material == GlassMaterial.solid) return 0;
    if (card || useSharedBackdrop) return blur;
    final base = material.blurFor(blur);
    return control == GlassControl.menu
        ? base + 6 * (menuProgress * 8).round() / 8
        : base;
  }

  final Color? tint;

  /// Sample the nearest [GlassBackdrop] with a matching blur when available.
  /// The default keeps real-time sampling of all layers below this widget.
  final bool useSharedBackdrop;
  final bool shadow, trackPointer, roundBottom;

  /// External press animation for a live control. Position is a fraction of
  /// the bounds, the radius is relative to its shorter side and progress is 0–1.
  final ({Offset position, double radius, double progress})? pressLight;
  final GlassMaterial material;
  static ui.FragmentProgram? _ready;
  static Future<ui.FragmentProgram?>? _program;
  static Future<ui.FragmentProgram?> preload() => _program ??= _load();
  static Future<ui.FragmentProgram?> _load() async {
    if (!ui.ImageFilter.isShaderFilterSupported) return null;
    try {
      return _ready = await _programFromAsset('lens.frag');
    } catch (error) {
      debugPrint('SoftGlass: using standard backdrop filter ($error)');
      return null;
    }
  }

  @override
  State<SoftGlass> createState() => _GlassState();
}

// Keep cards visible over black without painting a white border. Use a matrix
// for live filters and single textures. Multi-level wallpaper cards use
// their spatially varying shader instead.
final _softCard = _tone(1.8, .92, 29);
final _liquidCard = _tone(1.2, .97, 9);

ui.ColorFilter _tone(double saturation, double contrast, double lift) {
  const luma = [.2126, .7152, .0722];
  return ui.ColorFilter.matrix([
    for (var row = 0; row < 3; row++) ...[
      for (var column = 0; column < 3; column++)
        (row == column ? saturation : 0) +
            (contrast - saturation) * luma[column],
      0,
      lift,
    ],
    0,
    0,
    0,
    1,
    0,
  ]);
}

class _GlassState extends State<SoftGlass> {
  ui.FragmentShader? shader, sampler;
  _Texture? sampled;
  _GlassPyramid? pyramid;

  ui.FragmentShader? _selectLens(_Texture? source, bool sampling) {
    final layers = widget.card && widget.material.refracts
        ? source?.pyramid
        : null;
    // Turning off refraction keeps the local colour and the broad tint.
    final enabled =
        sampling &&
        (widget.control != null ||
            widget.material.refracts &&
                (widget.refraction > 0 || layers != null));
    if (!enabled) source = null;
    if (sampled != source || pyramid != layers) {
      sampled = source;
      pyramid = layers;
      sampler?.dispose();
      sampler = null;
      if (layers != null) {
        sampler = layers.program.fragmentShader();
        layers.bind(sampler!);
      } else if (source != null) {
        sampler = source.program?.fragmentShader()
          ?..setImageSampler(0, source.image, filterQuality: FilterQuality.low);
      }
    }
    if (!enabled || source != null) return sampler;
    return shader ??= SoftGlass._ready?.fragmentShader();
  }

  Offset? pointer;
  @override
  void initState() {
    super.initState();
    if (SoftGlass._ready != null) return;
    SoftGlass.preload().then((p) {
      if (mounted &&
          p != null &&
          (widget.material.refracts || widget.control != null)) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    shader?.dispose();
    sampler?.dispose();
    super.dispose();
  }

  void update(Offset? position) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || box.size.isEmpty) return;
    setState(
      () => pointer = position == null
          ? null
          : Offset(position.dx / box.size.width, position.dy / box.size.height),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final mode = widget.material;
    final solid = mode == GlassMaterial.solid;
    final liquid = mode == GlassMaterial.liquid;
    final control =
        widget.control == GlassControl.menu && widget.menuProgress < .5
        ? GlassControl.toolbar
        : widget.control;
    final rim = widget.rim && (widget.card || mode.refracts);
    final tint =
        widget.tint ??
        control?._tint(dark, solid) ??
        (dark ? const Color(0xB529292C) : const Color(0xA8FFFFFF));
    final light = widget.pressLight;
    final focus =
        light?.position ??
        (mode.refracts && widget.trackPointer ? pointer : null);
    final intensity = (light?.progress ?? 0.0) * (dark ? 1.0 : .8);
    final borderRadius = widget.roundBottom
        ? BorderRadius.circular(widget.radius)
        : BorderRadius.vertical(top: Radius.circular(widget.radius));
    final shape = RoundedSuperellipseBorder(borderRadius: borderRadius);
    final blur = widget.effectiveBlur;
    final shared = widget.useSharedBackdrop
        ? _SharedBackdrop.of(context)
        : null;
    final sampling = !solid && shared?.loading != true;
    final texture = sampling && shared?.blur == blur ? shared?.texture : null;
    final lens = _selectLens(texture, sampling);
    final dpr = texture == null ? MediaQuery.devicePixelRatioOf(context) : 1.0;
    if (texture == null && lens != null) {
      context.dependOnInheritedWidgetOfExactType<GlassMotion>();
    }
    final shaded = control != null && lens != null;
    final baseColor = shaded
        ? Colors.transparent
        : solid
        ? Color.alphaBlend(tint, Theme.of(context).colorScheme.surface)
        : tint;
    final tone = widget.card && !solid && pyramid == null
        ? (liquid ? _liquidCard : _softCard)
        : null;
    // A zero-sigma filter can be discarded by Impeller on GLES, leaving
    // the lens with an empty texture. Use a subpixel pass only for lenses.
    // Android specifies a blur radius for controls. Flutter takes sigma.
    final sigma = control != null && blur > 0 ? blur * .57735 + .5 / dpr : blur;
    final samplingBlur = lens != null && sigma < .05 ? .05 : sigma;
    final frost = ui.ImageFilter.blur(
      sigmaX: samplingBlur,
      sigmaY: samplingBlur,
      tileMode: TileMode.clamp,
    );
    final backdrop = tone != null && texture == null
        ? ui.ImageFilter.compose(outer: tone, inner: frost)
        : frost;
    if (lens != null) {
      final band = widget.card ? 5.0 : 10.0;
      final amount = widget.card ? 25.0 / 5 : 42.0 / 8;
      lens
        ..setFloat(2, widget.radius * dpr)
        ..setFloat(
          3,
          mode.refracts ? widget.refraction * dpr * (liquid ? amount : 1) : 0,
        )
        ..setFloat(4, pyramid?.blend ?? blur * .16 * dpr)
        ..setFloat(5, focus?.dx ?? .5)
        ..setFloat(6, focus?.dy ?? .5)
        ..setFloat(7, light == null && focus != null ? 1 : 0)
        ..setFloat(8, widget.edgeThickness.clamp(.25, 3.0))
        ..setFloat(9, rim ? (widget.card ? .18 : 1) : 0)
        ..setFloat(10, liquid ? band * dpr : 0);
      if (pyramid != null) {
        lens.setFloat(15, MediaQuery.devicePixelRatioOf(context));
      } else if (texture == null) {
        final bevel = control?._width ?? 0;
        lens
          ..setFloat(19, bevel)
          ..setFloat(20, bevel * 1.6 * widget.refraction / 8)
          ..setFloat(21, tint.r)
          ..setFloat(22, tint.g)
          ..setFloat(23, tint.b)
          ..setFloat(24, tint.a)
          ..setFloat(27, light?.radius ?? 0)
          ..setFloat(28, intensity);
      }
    }
    // A live action applies the spot in the shader. Use a radial gradient
    // for solid actions and renderers without image-filter shaders.
    final glow = light != null && shaded ? null : focus;
    final gradient = glow == null
        ? null
        : light == null
        ? RadialGradient(
            center: Alignment(glow.dx * 2 - 1, glow.dy * 2 - 1),
            radius: 1.3,
            colors: [
              Color.alphaBlend(const Color(0x35FFFFFF), baseColor),
              baseColor,
            ],
          )
        : _pressGradient(
            baseColor,
            glow,
            light.radius,
            intensity,
            light.progress,
          );
    final glass = ClipRSuperellipse(
      borderRadius: borderRadius,
      child: BackdropFilter(
        backdropGroupKey: widget.backdropGroupKey,
        enabled: sampling && texture == null,
        filterConfig: texture == null && lens != null
            ? _LiveLens(lens, backdrop, dpr, context)
            : ImageFilterConfig(backdrop),
        child: _SampleSurface(
          texture: texture,
          shader: lens,
          tone: tone,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              shape: shape,
              color: gradient == null ? baseColor : null,
              gradient: gradient,
            ),
            child: CustomPaint(
              // Both the control and shared card shaders paint their own rim.
              foregroundPainter: !rim || shaded || pyramid != null
                  ? null
                  : _Rim(
                      borderRadius,
                      dark,
                      widget.card,
                      widget.edgeThickness.clamp(.25, 3.0),
                    ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
    final track = mode.refracts && widget.trackPointer;
    return Listener(
      onPointerDown: track ? (e) => update(e.localPosition) : null,
      onPointerMove: track ? (e) => update(e.localPosition) : null,
      onPointerUp: track ? (_) => update(null) : null,
      onPointerCancel: track ? (_) => update(null) : null,
      child: control != null
          ? CustomPaint(
              painter: widget.shadow
                  ? _ControlShadow(
                      shape,
                      action: control == GlassControl.action ? tint : null,
                      centered:
                          control == GlassControl.toolbar ||
                          control == GlassControl.menu,
                    )
                  : null,
              child: glass,
            )
          : DecoratedBox(
              decoration: ShapeDecoration(
                shape: shape,
                shadows: widget.shadow
                    ? const [
                        BoxShadow(
                          color: Color(0x13000000),
                          blurRadius: 24,
                          offset: Offset(0, 4),
                        ),
                        BoxShadow(color: Color(0x09000000), blurRadius: 8),
                      ]
                    : null,
              ),
              child: glass,
            ),
    );
  }
}

// Sample the same white overlay as the live lens. The solid button darkens
// by 3% under the light, matching the non-glass text-button surface.
RadialGradient _pressGradient(
  Color color,
  Offset point,
  double radius,
  double intensity,
  double progress,
) {
  final base = Color.alphaBlend(
    Colors.black.withValues(alpha: .03 * progress),
    color,
  );
  final lit = base.withValues(
    red: math.min(1, 2 * base.r),
    green: math.min(1, 2 * base.g),
    blue: math.min(1, 2 * base.b),
  );
  Color stop(double distance) {
    final d = math.min(1.0, math.sqrt(distance * distance + .16));
    final alpha = .6 * (1 + .4 / d) * (1 - d * d * (3 - 2 * d)) * intensity;
    return Color.lerp(base, lit, alpha)!;
  }

  return RadialGradient(
    center: Alignment(point.dx * 2 - 1, point.dy * 2 - 1),
    radius: radius,
    colors: [for (var i = 0; i <= 10; i++) stop(i / 10)],
  );
}

/// Live controls can occupy a small part of the texture supplied to a
/// backdrop filter. Locate their lens at paint time, after layout.
class _LiveLens implements ImageFilterConfig {
  _LiveLens(this.shader, this.background, this.density, this.target)
    : view = View.of(target);
  final ui.FragmentShader shader;
  final ui.ImageFilter background;
  final double density;
  final BuildContext target;
  final ui.FlutterView view;

  @override
  ui.ImageFilter? get filter => null;
  @override
  String get debugShortDescription => 'SoftGlass';

  @override
  ui.ImageFilter resolve(ImageFilterContext context) {
    final box = context.bounds;
    // A repaint boundary starts its own paint coordinates. The backdrop can
    // still be the whole view, including the boundary's translation.
    final render = target.findRenderObject()! as RenderBox;
    final screen = MatrixUtils.transformRect(
      render.getTransformTo(null),
      Offset.zero & render.size,
    );
    shader
      ..setFloat(11, box.left * density)
      ..setFloat(12, box.top * density)
      ..setFloat(13, box.width * density)
      ..setFloat(14, box.height * density)
      ..setFloat(15, screen.left * density)
      ..setFloat(16, screen.top * density)
      ..setFloat(17, view.physicalSize.width)
      ..setFloat(18, view.physicalSize.height)
      ..setFloat(25, screen.width * density)
      ..setFloat(26, screen.height * density);
    return ui.ImageFilter.compose(
      outer: ui.ImageFilter.shader(shader),
      inner: background,
    );
  }
}

/// Directional highlights on the two faces turned towards the light. Paint
/// over the fill to keep the edge visible on both Skia and Impeller.
class _Rim extends CustomPainter {
  const _Rim(this.corners, this.dark, this.card, this.thickness);
  final double thickness;
  final BorderRadius corners;
  final bool dark, card;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.shortestSide < 4) return;
    final rect = Offset.zero & size;
    final base = card ? (dark ? .055 : .6) : (dark ? .32 : .96);
    final width = (card ? .8 : 1.55) * thickness;
    final light = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..shader = ui.Gradient.linear(
        rect.topLeft,
        rect.bottomRight,
        [
          for (final amount in const [1.0, .76, .14, .50, .92])
            Colors.white.withValues(alpha: base * amount),
        ],
        const [0, .18, .5, .8, 1],
      );
    canvas.drawRSuperellipse(
      corners.toRSuperellipse(rect).deflate(width / 2),
      light,
    );
  }

  @override
  bool shouldRepaint(_Rim oldDelegate) =>
      corners != oldDelegate.corners ||
      dark != oldDelegate.dark ||
      card != oldDelegate.card ||
      thickness != oldDelegate.thickness;
}
