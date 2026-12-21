// Ported from NexioUI ColorPalette and HsvAlphaSlider.
import 'dart:math' as math;
import 'package:flutter/gestures.dart'
    show PanGestureRecognizer, DeviceGestureSettings;
// Flutter OH and upstream Flutter share the SDK Material types.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Seven shades of twelve hues and a grayscale column. The caller owns the
/// color. Dragging the opacity control preserves arbitrary input RGB values.
class NexioColorPalette extends StatelessWidget {
  const NexioColorPalette({
    super.key,
    required this.color,
    required this.onChanged,
    this.colorLabel = 'Color',
    this.opacityLabel = 'Opacity',
    this.radius = 16,
    this.indicatorRadius = 10,
    this.showPreview = true,
  }) : assert(indicatorRadius > 3);

  final Color color;
  final ValueChanged<Color> onChanged;
  final String colorLabel, opacityLabel;
  final double radius, indicatorRadius;
  final bool showPreview;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final index = _Palette.nearest(color);
    final row = index ~/ _Palette.columns;
    final col = index % _Palette.columns;

    String hex(Color value) =>
        '#${(value.toARGB32() & 0xffffff).toRadixString(16).padLeft(6, '0').toUpperCase()}';
    String percent(double value) => '${(value.clamp(0, 1) * 100).round()}%';

    void select(int cell) {
      final next = _Palette.colors[cell].withValues(alpha: color.a);
      if (color.toARGB32() != next.toARGB32()) onChanged(next);
    }

    void alpha(double value) {
      final next = color.withValues(alpha: value.clamp(0, 1));
      if (color.toARGB32() != next.toARGB32()) onChanged(next);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showPreview) ...[
          DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const SizedBox(height: 26),
          ),
          const SizedBox(height: 12),
        ],
        Semantics(
          label: colorLabel,
          value: hex(color),
          increasedValue: index < _Palette.colors.length - 1
              ? hex(_Palette.colors[index + 1])
              : null,
          decreasedValue: index > 0 ? hex(_Palette.colors[index - 1]) : null,
          slider: true,
          onIncrease: index + 1 < _Palette.colors.length
              ? () => select(index + 1)
              : null,
          onDecrease: index > 0 ? () => select(index - 1) : null,
          child: _ColorTrack(
            height: 180,
            radius: radius,
            onPoint: (p, size) {
              final x = (p.dx * _Palette.columns / size.width).floor().clamp(
                0,
                _Palette.columns - 1,
              );
              final y = (p.dy * _Palette.rows / size.height).floor().clamp(
                0,
                _Palette.rows - 1,
              );
              select(
                y * _Palette.columns + (rtl ? _Palette.columns - 1 - x : x),
              );
            },
            background: _Palette(rtl),
            handle: _Handle(
              x:
                  (rtl ? _Palette.columns - col - .5 : col + .5) /
                  _Palette.columns,
              y: (row + .5) / _Palette.rows,
              radius: indicatorRadius,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Semantics(
          label: opacityLabel,
          value: percent(color.a),
          increasedValue: color.a < 1 ? percent(color.a + .05) : null,
          decreasedValue: color.a > 0 ? percent(color.a - .05) : null,
          slider: true,
          onIncrease: color.a < 1 ? () => alpha(color.a + .05) : null,
          onDecrease: color.a > 0 ? () => alpha(color.a - .05) : null,
          child: _ColorTrack(
            height: 26,
            radius: 13,
            background: _AlphaRamp(color.withValues(alpha: 1), rtl),
            handle: _Handle(
              x: rtl ? 1 - color.a : color.a,
              y: .5,
              radius: 10,
              inset: 13,
            ),
            onPoint: (p, size) {
              final x = rtl ? size.width - p.dx : p.dx;
              alpha((x - 13) / math.max(1, size.width - 26));
            },
          ),
        ),
      ],
    );
  }
}

/// The grid owns its drag even inside a scrolling dialog. Accepting the
/// first movement also lets a finger cross into an adjacent cell immediately.
class _ColorTrack extends StatelessWidget {
  const _ColorTrack({
    required this.height,
    required this.radius,
    required this.background,
    required this.handle,
    required this.onPoint,
  });
  final double height, radius;
  final CustomPainter background, handle;
  final void Function(Offset, Size) onPoint;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: LayoutBuilder(
      builder: (_, box) => RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        gestures: {
          PanGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<PanGestureRecognizer>(
                PanGestureRecognizer.new,
                (drag) {
                  drag.gestureSettings = const DeviceGestureSettings(
                    touchSlop: 0,
                  );
                  drag.onDown = (d) => onPoint(d.localPosition, box.biggest);
                  drag.onStart = (d) => onPoint(d.localPosition, box.biggest);
                  drag.onUpdate = (d) => onPoint(d.localPosition, box.biggest);
                },
              ),
        },
        child: ClipRSuperellipse(
          borderRadius: BorderRadius.circular(radius),
          child: CustomPaint(
            foregroundPainter: handle,
            child: RepaintBoundary(
              child: CustomPaint(
                painter: background,
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Palette extends CustomPainter {
  const _Palette(this.rtl);
  final bool rtl;
  static const rows = 7, columns = 13;
  static const shades = [
    (.10, 1.0),
    (.35, 1.0),
    (.70, 1.0),
    (1.0, .85),
    (1.0, .65),
    (1.0, .45),
    (1.0, .20),
  ];
  static final colors = [
    for (int y = 0; y < rows; y++) ...[
      for (int x = 0; x < columns - 1; x++)
        HSVColor.fromAHSV(1, x * 30, shades[y].$1, shades[y].$2).toColor(),
      HSVColor.fromAHSV(1, 0, 0, 1 - y / (rows - 1)).toColor(),
    ],
  ];

  static int nearest(Color color) {
    final hsv = HSVColor.fromColor(color);
    if (hsv.saturation < .05) {
      return ((1 - hsv.value) * (rows - 1)).round() * columns + columns - 1;
    }
    int best = 0;
    double distance = double.infinity;
    for (final (row, (s, v)) in shades.indexed) {
      final ds = s - hsv.saturation;
      final dv = v - hsv.value;
      if (ds * ds + dv * dv < distance) {
        distance = ds * ds + dv * dv;
        best = row;
      }
    }
    return best * columns + (hsv.hue / 30).round() % (columns - 1);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = false;
    final dx = size.width / columns, dy = size.height / rows;
    for (int i = 0; i < colors.length; i++) {
      final x = i % columns;
      canvas.drawRect(
        Rect.fromLTWH(
          (rtl ? columns - 1 - x : x) * dx,
          (i ~/ columns) * dy,
          dx,
          dy,
        ),
        paint..color = colors[i],
      );
    }
  }

  @override
  bool shouldRepaint(_Palette old) => old.rtl != rtl;
}

class _AlphaRamp extends CustomPainter {
  const _AlphaRamp(this.base, this.rtl);
  final Color base;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()..isAntiAlias = false;
    canvas.drawRect(rect, paint..color = const Color(0xffe8e8e8));
    paint.color = const Color(0xffb0b0b0);
    for (int y = 0; y * 6 < size.height; y++) {
      for (double x = y.isEven ? 0 : 6; x < size.width; x += 12) {
        canvas.drawRect(Rect.fromLTWH(x, y * 6, 6, 6), paint);
      }
    }
    final clear = base.withValues(alpha: 0);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          colors: rtl ? [base, clear] : [clear, base],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_AlphaRamp old) => old.base != base || old.rtl != rtl;
}

class _Handle extends CustomPainter {
  const _Handle({
    required this.x,
    required this.y,
    required this.radius,
    this.inset = 0,
  });
  final double x, y, radius, inset;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(
      inset + (size.width - inset * 2) * x,
      size.height * y,
    );
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    canvas.drawCircle(
      center,
      radius - 3,
      ring
        ..color = const Color(0x40000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
    );
    canvas.drawCircle(
      center,
      radius - 3,
      ring
        ..maskFilter = null
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_Handle old) =>
      old.x != x || old.y != y || old.radius != radius || old.inset != inset;
}
