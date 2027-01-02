part of 'soft_glass.dart';

/// Paint the 24 dp shadow outside the glass. Toolbar buttons have a centered
/// 2 dp spread. The floating bar and its buttons sit 4 dp above their shadow.
class _ControlShadow extends CustomPainter {
  const _ControlShadow(this.shape, {required this.centered, this.action});

  final ShapeBorder shape;
  final bool centered;
  final Color? action;
  static const _offset = 4.0;
  static const _extent = 34.0;
  static const _toolbar = [
    Color(0x0C000000),
    Color(0x0A000000),
    Color(0x07000000),
    Color(0x04000000),
    Color(0x02000000),
    Color(0x01000000),
    Color(0),
  ];
  static const _caps = [
    Color(0x0E000000),
    Color(0x0B000000),
    Color(0x07000000),
    Color(0x04000000),
    Color(0x01000000),
    Color(0),
  ];
  static const _sides = [
    Color(0x10000000),
    Color(0x0D000000),
    Color(0x08000000),
    Color(0x05000000),
    Color(0x02000000),
    Color(0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final mask = shape.getOuterPath(bounds);
    final r = size.height / 2;
    final offset = Offset(0, centered ? 0 : _offset);
    final spread = centered ? 2.0 : 0.0;
    final y = r + offset.dy;
    final end = size.width - r;
    final reach = r + spread + _extent;
    final area = bounds.inflate(_extent + spread).shift(offset);
    final paint = Paint();
    canvas.save();
    canvas.clipPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(area)
        ..addPath(mask, Offset.zero),
    );
    // The shadow is offset. Its cutout must stay at the original bounds.
    if (action != null) {
      canvas.drawPath(
        mask.shift(offset),
        BoxShadow(
          color: action!.withValues(alpha: .4),
          blurRadius: 10,
        ).toPaint(),
      );
    } else if (end < r || r <= _offset || (centered && end != r)) {
      canvas.drawPath(
        shape.getOuterPath(bounds.inflate(spread)).shift(offset),
        paint
          ..color = const Color(0x1A000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14.36),
      );
    } else {
      final distances = centered
          ? const [-2.0, 0.0, 4.0, 10.0, 18.0, 26.0, _extent]
          : const [-_offset, 0.0, 6.0, 12.0, 20.0, _extent];
      final stops = [for (final d in distances) (r + spread + d) / reach];
      void cap(double x, double left, double right) {
        paint.shader = ui.Gradient.radial(
          Offset(x, y),
          reach,
          centered ? _toolbar : _caps,
          stops,
        );
        canvas.drawRect(
          Rect.fromLTRB(left, area.top, right, area.bottom),
          paint,
        );
      }

      if (end == r) {
        cap(r, area.left, area.right);
      } else {
        cap(r, area.left, r);
        cap(end, end, area.right);
        paint.shader = ui.Gradient.linear(
          Offset(0, y),
          Offset(0, y + reach),
          _sides,
          stops,
          TileMode.mirror,
        );
        canvas.drawRect(Rect.fromLTRB(r, area.top, end, area.bottom), paint);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ControlShadow oldDelegate) =>
      shape != oldDelegate.shape ||
      centered != oldDelegate.centered ||
      action != oldDelegate.action;
}
