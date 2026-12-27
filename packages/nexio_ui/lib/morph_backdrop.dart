part of 'nexio_ui.dart';

/// Shares one clock between a flying card, its original slot and the backdrop.
/// Construct after the non-opaque route has been pushed.
class NexioCardMotion {
  NexioCardMotion(TransitionRoute<void> route) : completed = route.completed {
    final animation = route.animation!;
    double turn = animation.value;
    void trackTurn(AnimationStatus status) {
      if (status == AnimationStatus.reverse) turn = animation.value;
    }

    animation.addStatusListener(trackTurn);
    completed.whenComplete(() => animation.removeStatusListener(trackTurn));
    // The spring reaches the slot before its mathematical tail ends. Keep
    // its speed and the opacity handoff independent of route disposal time.
    final opening = route.transitionDuration.inMicroseconds;
    final ratio = opening == 0
        ? 1.0
        : route.reverseTransitionDuration.inMicroseconds / opening;
    Animation<double> returning(double scale) => scale == 1
        ? animation
        : animation.drive(
            Animatable<double>.fromCallback(
              (value) => animation.status == AnimationStatus.reverse
                  ? math.max(0.0, turn - (turn - value) * scale)
                  : value,
            ),
          );
    flight = returning(ratio);
    _clock = returning(ratio / _landing);
  }

  static const _landing = .42;

  /// End the route when the card is back in its slot. Pass [flight] to
  /// [NexioMorphTransition] so a shorter return keeps the same spring.
  static Duration returnDuration(Duration opening) => opening * _landing;

  late final Animation<double> flight;
  final Future<void> completed;
  late final Animation<double> _clock;
  static const _handoff = .16;
  late final sourceOpacity = _clock
      .drive(CurveTween(curve: const Interval(0, _handoff)))
      .drive(Tween(begin: 1.0, end: 0.0));
  late final overlayOpacity = _clock.drive(
    CurveTween(curve: const Interval(0, .24, curve: Curves.easeOutQuad)),
  );
  late final _background = _clock.drive(
    CurveTween(curve: const Interval(_handoff, 1)),
  );
}

/// Paints the page behind a button-to-page transition. A single snapshot per
/// direction keeps expensive content (charts, glass) out of the frame loop.
class NexioMorphBackdrop extends SnapshotPainter {
  final _snapshots = SnapshotController();
  final _origin = GlobalKey(debugLabel: 'morph source');
  Animation<double>? _motion;
  ValueListenable<bool>? _gesture;
  double _turn = 1;
  bool _dark = false;
  bool _card = false;

  /// A card can share the page's existing backdrop without wrapping each
  /// item in a separate full-screen layer.
  static NexioMorphBackdrop? maybeOf(BuildContext context) {
    final painter = context
        .findAncestorWidgetOfExactType<SnapshotWidget>()
        ?.painter;
    return painter is NexioMorphBackdrop ? painter : null;
  }

  /// Wrap the source inside [behind]. The key can follow the same action
  /// between a bottom bar and a side rail.
  Widget source(Widget child) => ListenableBuilder(
    listenable: _snapshots,
    builder: (context, button) => Opacity(
      opacity: !_card && _snapshots.allowSnapshotting ? 0 : 1,
      child: button,
    ),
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

  /// Keep a single mirrored background while a non-opaque card route is open.
  /// The page button stays visible. The caller hides the card that flew out.
  void followCard(NexioCardMotion card) {
    final motion = card._background;
    _follow(motion, card: true);
    card.completed.then((_) {
      if (_motion == motion) _disconnect();
    });
  }

  /// Pass the route's linear animation after pushing it. Navigator gestures
  /// use the platform's interactive transform and leave the source visible.
  void follow(Animation<double> motion, {ValueListenable<bool>? gesture}) =>
      _follow(motion, gesture: gesture);

  void _follow(
    Animation<double> motion, {
    ValueListenable<bool>? gesture,
    bool card = false,
  }) {
    _disconnect();
    _card = card;
    _motion = motion;
    _gesture = gesture;
    motion.addListener(_tick);
    motion.addStatusListener(_status);
    gesture?.addListener(_sync);
    _status(motion.status);
  }

  void _tick() {
    if (_card) _sync();
    notifyListeners();
  }

  void _status(AnimationStatus status) {
    if (status == AnimationStatus.reverse) _turn = _motion!.value;
    _sync();
    if (status == AnimationStatus.dismissed) _disconnect();
  }

  void _sync() {
    final motion = _motion!;
    if (_card) {
      _snapshots.allowSnapshotting = motion.value > 0;
    } else if (!motion.status.isAnimating || (_gesture?.value ?? false)) {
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
    _motion?.removeListener(_tick);
    _motion?.removeStatusListener(_status);
    _gesture = null;
    _motion = null;
    _card = false;
    _snapshots.allowSnapshotting = false;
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
    // The Android card uses a 12 dp RenderEffect radius on a half-size
    // layer. Flutter's filter takes a Gaussian sigma in logical pixels.
    final blur = (_card ? 8.0 : 12.0) * p * release(320);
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
    // Give the kernel mirrored samples beyond the viewport. Filtering
    // precisely to its edges blends in transparent black on Impeller.
    final rect = offset & size;
    canvas.save();
    canvas.clipRect(rect);
    canvas.drawRect(rect.inflate(blur * 3), paint);
    canvas.restore();
    shader.dispose();
    if (dim > 0) {
      final shade = _dark ? const Color(0xff2c2c2c) : Colors.black;
      final opacity = _dark ? .5 : (_card ? .32 : .45);
      canvas.drawRect(
        rect,
        Paint()..color = shade.withValues(alpha: dim * opacity),
      );
    }
  }
}
