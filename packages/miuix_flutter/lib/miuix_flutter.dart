// Miuix interactions and blur, adapted to Flutter's gesture arena.
import 'dart:ui' as ui;
// Keep the same Material types on Flutter OH 3.44 and newer Flutter SDKs.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart'
    show ImageFilterConfig, ImageFilterContext;

part 'slider.dart';
part 'switch.dart';
part 'progressive_blur.dart';

const miuixBlue = Color(0xff3482ff);

class MiuixSegments<T> extends StatelessWidget {
  const MiuixSegments({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.accent = miuixBlue,
  });
  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;
  final Color accent;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final item in options.entries)
        Semantics(
          button: true,
          selected: item.key == value,
          child: GestureDetector(
            onTap: () => onChanged(item.key),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: item.key == value
                    ? accent
                    : Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Text(
                item.value,
                style: TextStyle(
                  color: item.key == value
                      ? Colors.white
                      : Theme.of(context).hintColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

class MiuixBounce extends BouncingScrollPhysics {
  const MiuixBounce({super.parent})
    : super(decelerationRate: ScrollDecelerationRate.fast);

  /// Use with [DragStartBehavior.down] on pages that also bounce when short.
  /// The gesture recognizer still requires normal touch slop before scrolling.
  static const ScrollPhysics fromDown = _FromDownPhysics(parent: MiuixBounce());

  @override
  MiuixBounce applyTo(ScrollPhysics? ancestor) =>
      MiuixBounce(parent: buildParent(ancestor));
  @override
  double frictionFactor(double overscrollFraction) =>
      .47 * (1 - overscrollFraction) * (1 - overscrollFraction);
}

class _FromDownPhysics extends AlwaysScrollableScrollPhysics {
  const _FromDownPhysics({super.parent});

  @override
  _FromDownPhysics applyTo(ScrollPhysics? ancestor) =>
      _FromDownPhysics(parent: buildParent(ancestor));

  // Once the drag wins, preserve the distance travelled since pointer down.
  // BouncingScrollPhysics would otherwise trim it to a fraction of a drag.
  @override
  double? get dragStartDistanceMotionThreshold => null;
}
