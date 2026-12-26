part of 'nexio_ui.dart';

/// Reveals a card from [anchor] in global logical pixels. Layout always uses
/// the destination size. During motion a uniform scale and a centered clip
/// preserve the aspect ratio of text, icons and images inside the card.
///
/// Drive with a linear route animation, or pass [preEased] when the caller
/// already drives the progress with a spring.
class NexioMorphTransition extends SingleChildRenderObjectWidget {
  const NexioMorphTransition({
    super.key,
    required this.animation,
    required this.anchor,
    required super.child,
    this.sourceRadius = 10,
    this.targetRadius = 20,
    this.index = 0,
    this.count = 1,
    this.preEased = false,
    this.containColor,
    this.capsule,
    this.sourceImage,
  }) : assert(index >= 0 && index < count),
       assert(sourceRadius >= 0 && targetRadius >= 0);

  static const openDuration = Duration(milliseconds: 570);
  final Animation<double> animation;
  final Rect? anchor;
  final double sourceRadius, targetRadius;
  final int index, count;
  final bool preEased;

  /// If specified, keep the entire child visible and use this color for
  /// the uncovered parts of the moving surface. Otherwise crop to fill.
  final Color? containColor;

  /// A round button that stretches into a sheet, keeping its capsule ends
  /// through the first part of the motion. [sourceImage] belongs to the caller.
  final Color? capsule;
  final ui.Image? sourceImage;
  static const closeDuration = Duration(milliseconds: 520);

  @override
  RenderObject createRenderObject(BuildContext context) => _MorphBox(this);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _MorphBox renderObject,
  ) {
    renderObject.config = this;
  }
}

double _opening(double t) => 1 - math.pow(1 - t, 4.5).toDouble();

class _MorphBox extends RenderProxyBox {
  _MorphBox(this._config);
  NexioMorphTransition _config;
  Matrix4? _transform;
  RRect? _clip;
  double _turn = 1;

  set config(NexioMorphTransition value) {
    final wasComposited = alwaysNeedsCompositing;
    if (value.animation != _config.animation) {
      if (attached) _detachClock();
      _config = value;
      _turn = 1;
      if (attached) _attachClock();
    } else {
      _config = value;
    }
    if (wasComposited != alwaysNeedsCompositing)
      markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => _config.capsule != null && child != null;

  void _attachClock() {
    final a = _config.animation;
    a.addListener(markNeedsPaint);
    a.addStatusListener(_onStatus);
    if (a.status == AnimationStatus.reverse) _turn = a.value;
  }

  void _detachClock() {
    final a = _config.animation;
    a.removeListener(markNeedsPaint);
    a.removeStatusListener(_onStatus);
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.reverse) _turn = _config.animation.value;
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _attachClock();
  }

  @override
  void detach() {
    _detachClock();
    super.detach();
  }

  static final _shrink = SpringSimulation(
    SpringDescription.withDampingRatio(mass: 1, stiffness: 250, ratio: .78),
    1,
    0,
    0,
  );
  static final _drop = SpringSimulation(
    SpringDescription.withDampingRatio(mass: 1, stiffness: 200, ratio: .85),
    1,
    0,
    0,
  );

  (double, double) _progress() {
    final a = _config.animation;
    if (_config.preEased) return (a.value, a.value);
    final reversing = a.status == AnimationStatus.reverse;
    final t = (reversing ? _turn : a.value).clamp(0.0, 1.0);
    final lag = .84 * _config.index / math.max(2, _config.count - 1);
    final part = t * (1 - lag * (1 - t));
    final button = _config.capsule != null;
    final x = button ? _opening(part) : Curves.easeOutQuart.transform(part);
    final vertical = (part * 570 / 510).clamp(0.0, 1.0);
    final y = button
        ? 1.0 - math.pow(1 - vertical, 5).toDouble()
        : Curves.easeOutQuint.transform(vertical);
    if (!reversing || _turn <= 0) return (x, y);
    final seconds = math.max(
      0.0,
      (1 - a.value / _turn) * (button ? .52 * _turn : .61) -
          math.min(_config.index, 5) * .028,
    );
    return (x * _shrink.x(seconds), y * _drop.x(seconds));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final (x, y) = _progress();
    if (size.isEmpty || (x == 1 && y == 1)) {
      _clip = null;
      _transform = null;
      super.paint(context, offset);
      return;
    }
    final center = size.center(Offset.zero);
    final from = _config.anchor;
    final anchored = from != null && !from.isEmpty && from.isFinite;
    final local = anchored
        ? Rect.fromPoints(
            globalToLocal(from.topLeft),
            globalToLocal(from.bottomRight),
          )
        : Rect.fromCenter(
            center: center - const Offset(0, 14),
            width: size.width * .92,
            height: size.height * .92,
          );
    final dx = (local.center.dx - center.dx) * (1 - x);
    final dy = (local.center.dy - center.dy) * (1 - y);
    final width = math.max(
      1.0,
      local.width + (size.width - local.width) * (x < 0 ? x * .2 : x),
    );
    final capsule = _config.capsule;
    final h = capsule == null ? (x < 0 ? x * .4 : x) : math.max(0.0, x);
    final height = math.max(
      1.0,
      local.height + (size.height - local.height) * h,
    );
    final fill = _config.containColor;
    final scale = capsule != null
        ? width / size.width
        : fill == null
        ? math.max(width / size.width, height / size.height)
        : math.min(width / size.width, height / size.height);
    final tx = center.dx * (1 - scale) + dx;
    final ty =
        center.dy + dy - (capsule == null ? center.dy * scale : height / 2);
    final matrix = Matrix4.diagonal3Values(scale, scale, 1)
      ..setTranslationRaw(tx, ty, 0);
    final bounds = Rect.fromCenter(
      center: capsule == null
          ? center
          : Offset(center.dx, height / (2 * scale)),
      width: width / scale,
      height: height / scale,
    );
    final closing =
        _config.animation.status == AnimationStatus.reverse && _turn == 1;
    final hold = closing ? .2 : .16;
    final radius = capsule != null
        ? math.min(width, height) *
              .5 *
              ((.7 - x) / (.7 - hold)).clamp(0.0, 1.0)
        : _config.sourceRadius +
              (_config.targetRadius - _config.sourceRadius) * x.clamp(0.0, 1.0);
    final clip = RRect.fromRectAndRadius(
      bounds,
      Radius.circular(radius / scale),
    );
    _transform = matrix;
    _clip = clip;
    if (capsule != null) {
      final opacity = ((x - (closing ? .2 : .1)) / .4).clamp(0.0, 1.0);
      if (opacity < 1) {
        final frame = Rect.fromLTWH(
          offset.dx + tx,
          offset.dy + ty,
          width,
          height,
        );
        final shape = RRect.fromRectAndRadius(frame, Radius.circular(radius));
        final canvas = context.canvas;
        canvas.drawRRect(
          shape.inflate(2),
          Paint()
            ..color = Colors.black.withValues(alpha: .1 * (1 - opacity))
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
        );
        canvas.drawRRect(shape, Paint()..color = capsule);
        final image = _config.sourceImage;
        if (image != null) {
          final src = Rect.fromLTWH(
            0,
            0,
            image.width.toDouble(),
            image.height.toDouble(),
          );
          canvas.save();
          canvas.clipRRect(shape);
          canvas.drawImageRect(
            image,
            src,
            Rect.fromLTWH(
              frame.left,
              frame.top,
              width,
              width * image.height / image.width,
            ),
            Paint()..filterQuality = FilterQuality.low,
          );
          canvas.restore();
        }
        if (opacity == 0) return;
        context.pushOpacity(
          offset,
          (255 * opacity).round(),
          (c, o) => _paintPage(c, o, matrix, clip, fill),
        );
        return;
      }
    }
    _paintPage(context, offset, matrix, clip, fill);
  }

  void _paintPage(
    PaintingContext context,
    Offset offset,
    Matrix4 matrix,
    RRect clip,
    Color? fill,
  ) {
    final bounds = clip.outerRect;
    context.pushTransform(needsCompositing, offset, matrix, (c, o) {
      if (fill != null)
        c.canvas.drawRRect(clip.shift(o), Paint()..color = fill);
      c.pushClipRRect(needsCompositing, o, bounds, clip, super.paint);
    });
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    return result.addWithPaintTransform(
      transform: _transform,
      position: position,
      hitTest: (r, p) {
        if (_clip != null && !_clip!.contains(p)) return false;
        return super.hitTest(r, position: p);
      },
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    super.applyPaintTransform(child, transform);
    final matrix = _transform;
    if (matrix != null) transform.multiply(matrix);
  }
}
