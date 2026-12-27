part of 'soft_glass.dart';

/// The floating bar and its buttons cast the same 24 dp shadow, 4 dp down.
/// The falloff is constant on the straight section and slightly lighter on
/// the round ends. Paint it outside the glass without blurring another layer.
class _ControlShadow extends CustomPainter {
  const _ControlShadow(this.shape);

  final ShapeBorder shape;
  static const _offset = 4.0;
  static const _extent = 34.0;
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
    final y = r + _offset;
    final end = size.width - r;
    final reach = r + _extent;
    final area = bounds.inflate(_extent).shift(const Offset(0, _offset));
    final paint = Paint();
    canvas.save();
    canvas.clipPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(area)
        ..addPath(mask, Offset.zero),
    );
    // Non-capsule controls still use their actual outline.
    if (end < r || r <= _offset) {
      canvas.drawPath(
        mask.shift(const Offset(0, _offset)),
        paint
          ..color = const Color(0x1A000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14.36),
      );
    } else {
      final stops = [
        for (final distance in const [-_offset, 0.0, 6.0, 12.0, 20.0, _extent])
          (r + distance) / reach,
      ];
      void cap(double x, double left, double right) {
        paint.shader = ui.Gradient.radial(Offset(x, y), reach, _caps, stops);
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
  bool shouldRepaint(_ControlShadow oldDelegate) => shape != oldDelegate.shape;
}
