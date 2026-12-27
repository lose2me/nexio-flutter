part of 'soft_glass.dart';

/// Shares a prefiltered static background with many moving [SoftGlass] tiles.
///
/// Give [revision] a new value whenever the background changes, including
/// when a photo finishes decoding. Disable the cache for animated backgrounds.
/// The background must fill the available, bounded area. The child stays
/// mounted while a capture is pending. Failed captures use live filters.
///
/// Descendants opt in with [SoftGlass.useSharedBackdrop]. Their [SoftGlass.blur]
/// must match [blur]. They sample only the background, never another tile.
/// Leave overlays that need to refract moving content on the live path.
class GlassBackdrop extends StatefulWidget {
  const GlassBackdrop({
    super.key,
    required this.background,
    required this.revision,
    required this.child,
    this.enabled = true,
    this.loading = false,
    this.usePyramid = false,
    this.blur = 12,
    this.motion,
  }) : assert(blur >= 0);

  final Widget background, child;
  final Object revision;
  final bool enabled;

  /// Use the wallpaper's multi-scale brightness and blur for [SoftGlass.card].
  /// Ordinary surfaces need only the default single prefiltered texture.
  final bool usePyramid;

  /// Until the first image arrives, paint opted-in tiles without sampling
  /// the empty background. This keeps the content and its gestures mounted.
  final bool loading;
  final double blur;

  /// Additional translation or scale between the background and its tiles.
  /// ScrollView and PageView movement is observed automatically.
  final Listenable? motion;

  /// Whether the nearest backdrop is waiting for its image or card layers.
  /// An overlay can skip filtering the temporary background during this time.
  static bool isLoadingOf(BuildContext context) =>
      _SharedBackdrop.of(context)?.loading ?? false;

  static Future<ui.FragmentProgram?>? _program;
  static Future<ui.FragmentProgram?> preload() => _program ??= _load();
  static Future<ui.FragmentProgram?> _load() async {
    try {
      return await _programFromAsset('texture.frag');
    } catch (error) {
      debugPrint('SoftGlass: using ordinary image sampling ($error)');
      return null;
    }
  }

  @override
  State<GlassBackdrop> createState() => _GlassBackdropState();
}

class _GlassBackdropState extends State<GlassBackdrop> {
  final _background = GlobalKey();
  final _scroll = ValueNotifier(0);
  _Texture? _texture;
  Object? _revision;
  int _generation = 0;
  bool _preparing = false;

  void _refresh(Size area, double density) {
    if (widget.loading && widget.usePyramid) {
      // Load the shaders in parallel with the image decoder.
      GlassBackdrop.preload().ignore();
      _GlassPyramid.programs.ignore();
    }
    final revision = widget.enabled && !widget.loading
        ? (
            widget.revision,
            area,
            density,
            widget.blur,
            widget.motion,
            widget.usePyramid,
          )
        : null;
    if (revision == _revision) return;
    _revision = revision;
    final id = ++_generation;
    _texture?.dispose();
    _texture = null;
    final capture = revision != null && !area.isEmpty && area.isFinite;
    // Avoid one live backdrop read per card before their shared image arrives.
    _preparing = capture && widget.usePyramid;
    if (!capture) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _generation != id) return;
      _capture(id, density);
    });
  }

  Future<void> _capture(int id, double density) async {
    ui.Image? frame;
    _Texture? texture;
    try {
      final box = _background.currentContext?.findRenderObject();
      if (box is! RenderRepaintBoundary ||
          !box.attached ||
          !box.hasSize ||
          box.size.isEmpty) {
        return;
      }
      final sigma = widget.blur;
      final pyramid = widget.usePyramid ? _GlassPyramid.programs : null;
      // Match the reference wallpaper's maximum edge for card optics. For a
      // plain blur, sample just enough pixels to represent the chosen sigma.
      final resolution = sigma == 0 ? density : math.max(.75, 3 / sigma);
      final ratio = pyramid == null
          ? math.min(math.min(density, resolution), 2048 / box.size.longestSide)
          : math.min(density, _GlassPyramid.maxEdge / box.size.longestSide);
      final program = GlassBackdrop.preload();
      // The pyramid accepts a deferred GPU image. Queue its first pass
      // without waiting for the background to finish on the raster thread.
      frame = pyramid == null
          ? await box.toImage(pixelRatio: ratio)
          : box.toImageSync(pixelRatio: ratio);
      final lens = await program;
      final effects = await pyramid;
      if (!mounted || _generation != id) return;
      final layers = effects == null
          ? null
          : _GlassPyramid.build(frame, sigma * ratio, effects);
      if (layers != null) {
        frame.dispose();
        frame = layers.images.first;
      } else if (sigma > .01) {
        final original = frame;
        frame = await _blur(original, sigma * ratio);
        original.dispose();
        if (!mounted || _generation != id) return;
      }
      texture = _Texture(
        frame,
        box,
        lens,
        Listenable.merge([_scroll, widget.motion]),
        layers,
      );
      frame = null;
    } catch (error) {
      debugPrint('SoftGlass: using live backdrop ($error)');
    } finally {
      frame?.dispose();
      if (mounted && _generation == id) {
        setState(() {
          _texture = texture;
          _preparing = false;
        });
      }
    }
  }

  static Future<ui.Image> _blur(ui.Image source, double sigma) async {
    final recorder = ui.PictureRecorder();
    final paint = Paint()
      ..imageFilter = ui.ImageFilter.blur(
        sigmaX: sigma,
        sigmaY: sigma,
        tileMode: TileMode.clamp,
      );
    Canvas(recorder).drawImage(source, Offset.zero, paint);
    final picture = recorder.endRecording();
    try {
      return await picture.toImage(source.width, source.height);
    } finally {
      picture.dispose();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _texture?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      _refresh(box.biggest, MediaQuery.devicePixelRatioOf(context));
      return Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(key: _background, child: widget.background),
          _SharedBackdrop(
            texture: _texture,
            blur: widget.blur,
            loading: widget.loading || _preparing,
            child: NotificationListener<ScrollNotification>(
              onNotification: (event) {
                if (_texture != null && event is ScrollUpdateNotification) {
                  _scroll.value++;
                }
                return false;
              },
              child: widget.child,
            ),
          ),
        ],
      );
    },
  );
}

class _SharedBackdrop extends InheritedWidget {
  const _SharedBackdrop({
    required this.texture,
    required this.blur,
    required this.loading,
    required super.child,
  });
  final _Texture? texture;
  final double blur;
  final bool loading;

  static _SharedBackdrop? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SharedBackdrop>();

  @override
  bool updateShouldNotify(_SharedBackdrop oldWidget) =>
      texture != oldWidget.texture ||
      blur != oldWidget.blur ||
      loading != oldWidget.loading;
}

class _Texture {
  const _Texture(
    this.image,
    this.anchor,
    this.program,
    this.motion,
    this.pyramid,
  );
  final ui.Image image;
  final RenderBox anchor;
  final ui.FragmentProgram? program;
  final Listenable motion;
  final _GlassPyramid? pyramid;

  void dispose() {
    if (pyramid case final layers?) {
      layers.dispose();
    } else {
      image.dispose();
    }
  }
}

class _SampleSurface extends SingleChildRenderObjectWidget {
  const _SampleSurface({
    required this.texture,
    required this.shader,
    required this.tone,
    required super.child,
  });
  final _Texture? texture;
  final ui.FragmentShader? shader;
  final ui.ColorFilter? tone;
  @override
  _RenderSampleSurface createRenderObject(BuildContext context) =>
      _RenderSampleSurface(texture, shader, tone);
  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSampleSurface renderObject,
  ) => renderObject.update(texture, shader, tone);
}

class _RenderSampleSurface extends RenderProxyBox {
  _RenderSampleSurface(this.texture, this.shader, this.tone);
  ui.ColorFilter? tone;
  _Texture? texture;
  ui.FragmentShader? shader;
  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    texture?.motion.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    texture?.motion.removeListener(markNeedsPaint);
    super.detach();
  }

  void update(_Texture? next, ui.FragmentShader? lens, ui.ColorFilter? color) {
    if (next == null && texture == null) return;
    if (attached && texture?.motion != next?.motion) {
      texture?.motion.removeListener(markNeedsPaint);
      next?.motion.addListener(markNeedsPaint);
    }
    texture = next;
    shader = lens;
    tone = color;
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final source = texture;
    if (source != null &&
        source.anchor.attached &&
        source.anchor.hasSize &&
        !size.isEmpty) {
      // Scrolling can move an entire repaint boundary. Resolve coordinates
      // during paint so the lens remains aligned after tab and page changes.
      final view = source.anchor.size;
      final rect = MatrixUtils.transformRect(
        getTransformTo(source.anchor),
        Offset.zero & size,
      );
      if (!rect.isEmpty && rect.isFinite && rect.overlaps(Offset.zero & view)) {
        final origin = Offset(rect.left / view.width, rect.top / view.height);
        final extent = Size(rect.width / view.width, rect.height / view.height);
        final lens = shader;
        final canvas = context.canvas;
        final paint = Paint()..colorFilter = tone;
        if (lens == null) {
          final image = source.image;
          canvas.drawImageRect(
            image,
            Offset(origin.dx * image.width, origin.dy * image.height) &
                Size(extent.width * image.width, extent.height * image.height),
            offset & size,
            paint..filterQuality = FilterQuality.low,
          );
        } else {
          lens
            ..setFloat(0, size.width)
            ..setFloat(1, size.height)
            ..setFloat(11, origin.dx)
            ..setFloat(12, origin.dy)
            ..setFloat(13, extent.width)
            ..setFloat(14, extent.height);
          canvas.save();
          canvas.translate(offset.dx, offset.dy);
          canvas.drawRect(Offset.zero & size, paint..shader = lens);
          canvas.restore();
        }
      }
    }
    super.paint(context, offset);
  }
}
