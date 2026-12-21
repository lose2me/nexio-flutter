// Dart implementation of SoftGlass surfaces. See NOTICE for attribution.
import 'dart:ui' as ui;
// Keep the same Material types on Flutter OH 3.44 and newer Flutter SDKs.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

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
    this.tint,
    this.shadow = true,
    this.material = GlassMaterial.soft,
    this.trackPointer = true,
    this.roundBottom = true,
  }) : assert(radius >= 0),
       assert(blur >= 0),
       assert(refraction >= 0);
  final Widget child;
  final double radius, blur, refraction;
  final Color? tint;
  final bool shadow, trackPointer, roundBottom;
  final GlassMaterial material;
  static Future<ui.FragmentProgram?>? _program;
  static Future<ui.FragmentProgram?> preload() => _program ??= _load();
  static Future<ui.FragmentProgram?> _load() async {
    if (!ui.ImageFilter.isShaderFilterSupported) return null;
    try {
      return await ui.FragmentProgram.fromAsset(
        'packages/soft_glass/shaders/lens.frag',
      );
    } catch (error) {
      debugPrint('SoftGlass: using standard backdrop filter ($error)');
      return null;
    }
  }

  @override
  State<SoftGlass> createState() => _GlassState();
}

class _GlassState extends State<SoftGlass> {
  ui.FragmentShader? shader;
  Offset? pointer;
  @override
  void initState() {
    super.initState();
    SoftGlass.preload().then((p) {
      if (mounted && p != null) setState(() => shader = p.fragmentShader());
    });
  }

  @override
  void dispose() {
    shader?.dispose();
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
    final lens = shader;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    ui.ImageFilter? optics;
    final backdrop = ui.ImageFilter.blur(
      sigmaX: blur,
      sigmaY: blur,
      tileMode: TileMode.clamp,
    );
    if (!solid &&
        widget.material == GlassMaterial.soft &&
        lens != null &&
        widget.refraction > 0) {
      lens
        ..setFloat(2, widget.radius * dpr)
        ..setFloat(3, widget.refraction * dpr)
        ..setFloat(4, blur * .16 * dpr)
        ..setFloat(5, focus?.dx ?? .5)
        ..setFloat(6, focus?.dy ?? .5)
        ..setFloat(7, focus == null ? 0 : 1);
      // A composed runtime filter can sample the whole backing texture
      // on GLES. The blur pass supplies surface-local coordinates, even
      // when its sigma is zero. Keep both layer slots stable as the shader
      // loads so text fields and gesture recognizers keep their state.
      optics = ui.ImageFilter.shader(lens);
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
            enabled: !solid,
            filter: backdrop,
            child: BackdropFilter(
              filter: optics ?? backdrop,
              enabled: optics != null,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  shape: shape.copyWith(
                    side: BorderSide(
                      width: .8,
                      color: Colors.white.withValues(
                        alpha: solid
                            ? 0
                            : dark
                            ? .13
                            : .55,
                      ),
                    ),
                  ),
                  // ShapeDecoration accepts a color or a gradient. Blend the
                  // highlight into the actual tint, including its alpha.
                  color: focus == null ? baseColor : null,
                  gradient: focus == null
                      ? null
                      : RadialGradient(
                          center: Alignment(focus.dx * 2 - 1, focus.dy * 2 - 1),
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
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
