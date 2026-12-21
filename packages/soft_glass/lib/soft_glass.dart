// Dart implementation of SoftGlass surfaces. See NOTICE for attribution.
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
// Keep the same Material types on Flutter OH 3.44 and newer Flutter SDKs.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

part 'glass_bud.dart';
part 'glass_backdrop.dart';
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

enum GlassMaterial { soft, frost, solid }

/// Samples the actual layer behind the child. Shaders are shared by program,
/// never by instance: two surfaces may have different optical parameters.
class SoftGlass extends StatefulWidget {
  const SoftGlass({
    super.key,
    required this.child,
    this.radius = 26,
    this.blur = 12,
    this.refraction = 8,
    this.edgeThickness = 1,
    this.rim = true,
    this.tint,
    this.useSharedBackdrop = false,
    this.shadow = true,
    this.material = GlassMaterial.soft,
    this.trackPointer = true,
    this.roundBottom = true,
  }) : assert(radius >= 0),
       assert(blur >= 0),
       assert(refraction >= 0),
       assert(edgeThickness > 0);
  final Widget child;
  final double radius, blur, refraction;

  /// Scales the refraction band independently of the depth of the lens.
  final double edgeThickness;

  /// Directional specular light and the painted edge share this switch.
  final bool rim;
  final Color? tint;

  /// Sample the nearest [GlassBackdrop] with a matching blur when available.
  /// The default keeps real-time sampling of all layers below this widget.
  final bool useSharedBackdrop;
  final bool shadow, trackPointer, roundBottom;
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

class _GlassState extends State<SoftGlass> {
  ui.FragmentShader? shader, sampler;
  _Texture? sampled;

  ui.FragmentShader? _selectLens(_Texture? source) {
    if (sampled != source) {
      sampled = source;
      sampler?.dispose();
      sampler = source?.program?.fragmentShader();
      if (source != null) sampler?.setImageSampler(0, source.image);
    }
    return source == null ? shader : sampler;
  }

  Offset? pointer;
  @override
  void initState() {
    super.initState();
    final ready = SoftGlass._ready;
    if (ready != null) {
      shader = ready.fragmentShader();
      return;
    }
    SoftGlass.preload().then((p) {
      if (mounted && p != null) setState(() => shader = p.fragmentShader());
    });
  }

  @override
  void dispose() {
    shader?.dispose();
    sampler?.dispose();
    super.dispose();
  }

  void update(Offset? position) {
    if (!widget.trackPointer ||
        !mounted ||
        widget.material == GlassMaterial.solid) {
      return;
    }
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
    final solid = widget.material == GlassMaterial.solid;
    final tint =
        widget.tint ??
        (dark ? const Color(0xB529292C) : const Color(0xA8FFFFFF));
    final baseColor = solid
        ? Color.alphaBlend(tint, Theme.of(context).colorScheme.surface)
        : tint;
    final focus = !solid && widget.trackPointer ? pointer : null;
    final borderRadius = widget.roundBottom
        ? BorderRadius.circular(widget.radius)
        : BorderRadius.vertical(top: Radius.circular(widget.radius));
    final shape = RoundedSuperellipseBorder(borderRadius: borderRadius);
    final blur = widget.blur;
    final texture = !solid && widget.useSharedBackdrop
        ? _SharedBackdrop.of(context, blur)
        : null;
    final lens = _selectLens(texture);
    final dpr = texture == null ? MediaQuery.devicePixelRatioOf(context) : 1.0;
    ui.ImageFilter? optics;
    final refract =
        widget.material == GlassMaterial.soft &&
        lens != null &&
        widget.refraction > 0;
    // A zero-sigma filter can be discarded by Impeller on GLES, leaving
    // the lens with an empty texture. Use a subpixel pass only for lenses.
    final samplingBlur = refract && blur < .05 ? .05 : blur;
    final backdrop = ui.ImageFilter.blur(
      sigmaX: samplingBlur,
      sigmaY: samplingBlur,
      tileMode: TileMode.clamp,
    );
    if (refract) {
      lens
        ..setFloat(2, widget.radius * dpr)
        ..setFloat(3, widget.refraction * dpr)
        ..setFloat(4, blur * .16 * dpr)
        ..setFloat(5, focus?.dx ?? .5)
        ..setFloat(6, focus?.dy ?? .5)
        ..setFloat(7, focus == null ? 0 : 1)
        ..setFloat(8, widget.edgeThickness.clamp(.25, 3.0))
        ..setFloat(9, widget.rim ? 1 : 0);
      // Keep both layer slots stable while loading the shader so text
      // fields and gesture recognizers retain their state.
      if (texture == null) optics = ui.ImageFilter.shader(lens);
    }
    return Listener(
      onPointerDown: (e) => update(e.localPosition),
      onPointerMove: (e) => update(e.localPosition),
      onPointerUp: (_) => update(null),
      onPointerCancel: (_) => update(null),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: shape,
          shadows: !widget.shadow
              ? null
              : const [
                  BoxShadow(
                    color: Color(0x13000000),
                    blurRadius: 24,
                    offset: Offset(0, 4),
                  ),
                  BoxShadow(color: Color(0x09000000), blurRadius: 8),
                ],
        ),
        child: ClipRSuperellipse(
          borderRadius: borderRadius,
          child: BackdropFilter(
            enabled: !solid && texture == null,
            filter: backdrop,
            child: BackdropFilter(
              filter: optics ?? backdrop,
              enabled: optics != null,
              child: _SampleSurface(
                texture: texture,
                shader: refract ? lens : null,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    shape: shape,
                    // ShapeDecoration accepts a color or a gradient. Blend the
                    // highlight into the actual tint, including its alpha.
                    color: focus == null ? baseColor : null,
                    gradient: focus == null
                        ? null
                        : RadialGradient(
                            center: Alignment(
                              focus.dx * 2 - 1,
                              focus.dy * 2 - 1,
                            ),
                            radius: 1.3,
                            colors: [
                              Color.alphaBlend(
                                const Color(0x35FFFFFF),
                                baseColor,
                              ),
                              baseColor,
                            ],
                          ),
                  ),
                  child: CustomPaint(
                    foregroundPainter: solid || !widget.rim
                        ? null
                        : _Rim(
                            borderRadius,
                            dark,
                            widget.material == GlassMaterial.soft,
                            widget.edgeThickness.clamp(.25, 3.0),
                          ),
                    child: widget.child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Directional highlights on the two faces turned towards the light. Paint
/// over the fill to keep the edge visible on both Skia and Impeller.
class _Rim extends CustomPainter {
  const _Rim(this.corners, this.dark, this.soft, this.thickness);
  final double thickness;
  final BorderRadius corners;
  final bool dark, soft;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.shortestSide < 4) return;
    final rect = Offset.zero & size;
    final base = dark ? .32 : .96;
    final width = (soft ? 1.55 : .8) * thickness;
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
      soft != oldDelegate.soft ||
      thickness != oldDelegate.thickness;
}
