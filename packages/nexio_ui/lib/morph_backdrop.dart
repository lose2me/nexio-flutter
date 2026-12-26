part of 'nexio_ui.dart';

/// Paints the page behind a button-to-page transition. A single snapshot per
/// direction keeps expensive content (charts, glass) out of the frame loop.
class NexioMorphBackdrop extends SnapshotPainter {
  final _snapshots = SnapshotController();
  final _origin = GlobalKey(debugLabel: 'morph source');
  Animation<double>? _motion;
  ValueListenable<bool>? _gesture;
  double _turn = 1;
  bool _dark = false;

  /// Wrap the source inside [behind]. The key can follow the same action
  /// between a bottom bar and a side rail.
  Widget source(Widget child) => ListenableBuilder(
    listenable: _snapshots,
    builder: (context, button) =>
        Opacity(opacity: _snapshots.allowSnapshotting ? 0 : 1, child: button),
    child: RepaintBoundary(key: _origin, child: child),
  );

  BuildContext? get origin => _origin.currentContext;

  /// The caller owns this small image and must dispose it with the route.
  ui.Image? capture() {
    final box = origin?.findRenderObject();
    if (box is! RenderRepaintBoundary || !box.hasSize || box.size.isEmpty)
      return null;
    return box.toImageSync(pixelRatio: MediaQuery.devicePixelRatioOf(origin!));
  }

  Widget behind(Widget child, {required bool dark}) {
    _dark = dark;
    return SnapshotWidget(
      controller: _snapshots,
      mode: SnapshotMode.permissive,
      autoresize: true,
      painter: this,
      child: child,
    );
  }

  /// Pass the route's linear animation after pushing it. Navigator gestures
  /// use the platform's interactive transform and leave the source visible.
  void follow(Animation<double> motion, {ValueListenable<bool>? gesture}) {
    _disconnect();
    _motion = motion;
    _gesture = gesture;
    motion.addListener(notifyListeners);
    motion.addStatusListener(_status);
    gesture?.addListener(_sync);
    _status(motion.status);
  }

  void _status(AnimationStatus status) {
    if (status == AnimationStatus.reverse) _turn = _motion!.value;
    _sync();
    if (status == AnimationStatus.dismissed) _disconnect();
  }

  void _sync() {
    final motion = _motion!;
    if (!motion.status.isAnimating || (_gesture?.value ?? false)) {
      _snapshots.allowSnapshotting = false;
    } else if (!_snapshots.allowSnapshotting) {
      // Let the new route lay out first. At the end points the background
      // is unchanged or the foreground is still completely opaque.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_motion == motion &&
            motion.status.isAnimating &&
            !(_gesture?.value ?? false)) {
          _snapshots.allowSnapshotting = true;
        }
      });
    }
  }

  void _disconnect() {
    _gesture?.removeListener(_sync);
    _motion?.removeListener(notifyListeners);
    _motion?.removeStatusListener(_status);
    _gesture = null;
    _motion = null;
  }

  @override
  void dispose() {
    _disconnect();
    _snapshots.dispose();
    super.dispose();
  }

  @override
  bool shouldRepaint(covariant NexioMorphBackdrop old) => old != this;

  @override
  void paint(
    PaintingContext context,
    Offset offset,
    Size size,
    PaintingContextCallback painter,
  ) => painter(context, offset);

  @override
  void paintSnapshot(
    PaintingContext context,
    Offset offset,
    Size size,
    ui.Image image,
    Size sourceSize,
    double pixelRatio,
  ) {
    final a = _motion!;
    final closing = a.status == AnimationStatus.reverse;
    final start = closing ? _turn : a.value;
    final elapsed = closing ? math.max(0.0, (start - a.value) * 520) : 0.0;
    double release(double ms) {
      final t = math.max(0.0, 1 - elapsed / ms);
      return t * t * t;
    }

    final p = _opening(start);
    final scale = 1 - .1 * _opening(start * 570 / 750) * release(520);
    final blur = 12 * p * release(320);
    final dim = closing ? p * _MorphBox._shrink.x(elapsed / 1000) : p;
    final canvas = context.canvas;
    final center = size.center(offset);
    final factor = scale / pixelRatio;
    final matrix = Matrix4.diagonal3Values(factor, factor, 1)
      ..setTranslationRaw(
        center.dx - size.width * scale / 2,
        center.dy - size.height * scale / 2,
        0,
      );
    final shader = ui.ImageShader(
      image,
      TileMode.mirror,
      TileMode.mirror,
      matrix.storage,
      filterQuality: FilterQuality.low,
    );
    final paint = Paint()..shader = shader;
    if (blur > .01) {
      paint.imageFilter = ui.ImageFilter.blur(
        sigmaX: blur,
        sigmaY: blur,
        tileMode: TileMode.mirror,
      );
    }
    canvas.drawRect(offset & size, paint);
    shader.dispose();
    if (dim > 0) {
      canvas.drawRect(
        offset & size,
        Paint()
          ..color = (_dark ? const Color(0xff2c2c2c) : Colors.black).withValues(
            alpha: dim * (_dark ? .5 : .45),
          ),
      );
    }
  }
}
