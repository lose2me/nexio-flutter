// Miuix interactions and blur, adapted to Flutter's gesture arena.
import 'dart:ui' as ui;
// Keep the same Material types on Flutter OH 3.44 and newer Flutter SDKs.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

part 'slider.dart';

const miuixBlue = Color(0xff3482ff);

class MiuixSwitch extends StatefulWidget {
  const MiuixSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor = miuixBlue,
    this.haptics = true,
    this.label,
  });
  final bool value, haptics;
  final ValueChanged<bool>? onChanged;
  final Color activeColor;
  final String? label;
  @override
  State<MiuixSwitch> createState() => _SwitchState();
}

class _SwitchState extends State<MiuixSwitch> {
  double? drag;
  void change(bool value) {
    if (value == widget.value || widget.onChanged == null) return;
    if (widget.haptics) HapticFeedback.selectionClick();
    widget.onChanged!(value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onChanged != null;
    final on = widget.value;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final t = drag ?? (on ? 1.0 : 0.0);
    final toggle = enabled ? () => change(!on) : null;
    return Semantics(
      label: widget.label,
      toggled: on,
      enabled: enabled,
      onTap: toggle,
      child: FocusableActionDetector(
        enabled: enabled,
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              toggle?.call();
              return null;
            },
          ),
        },
        child: GestureDetector(
          excludeFromSemantics: true,
          behavior: HitTestBehavior.opaque,
          onTap: toggle,
          onHorizontalDragStart: enabled
              ? (_) => setState(() => drag = t)
              : null,
          onHorizontalDragUpdate: enabled
              ? (d) => setState(
                  () => drag = (drag! + d.delta.dx * (rtl ? -1 : 1) / 22).clamp(
                    0,
                    1,
                  ),
                )
              : null,
          onHorizontalDragEnd: enabled
              ? (e) {
                  final v = e.velocity.pixelsPerSecond.dx * (rtl ? -1 : 1);
                  final next = v.abs() > 320 ? v > 0 : (drag ?? t) > .5;
                  setState(() => drag = null);
                  change(next);
                }
              : null,
          onHorizontalDragCancel: () => setState(() => drag = null),
          child: Opacity(
            opacity: enabled ? 1 : .4,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: AnimatedContainer(
                  width: 48,
                  height: 26,
                  duration: drag == null
                      ? const Duration(milliseconds: 200)
                      : Duration.zero,
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.all(3),
                  alignment: AlignmentDirectional(t * 2 - 1, 0),
                  decoration: BoxDecoration(
                    color: Color.lerp(
                      dark ? const Color(0xff444446) : const Color(0xffeaeaea),
                      widget.activeColor,
                      t,
                    ),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: Color(0x13000000), blurRadius: 3),
                      ],
                    ),
                    child: SizedBox.square(dimension: 20),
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

/// A fading backdrop for sticky headers. Each clipped band samples its own
/// part of the page, with sigma increasing toward the opaque edge.
class ProgressiveBlur extends StatelessWidget {
  const ProgressiveBlur({
    super.key,
    this.sigma = 16,
    this.bands = 6,
    this.tintOpacity = .86,
    this.reverse = false,
    this.color,
    this.child,
  }) : assert(bands > 0 && bands <= 32),
       assert(tintOpacity >= 0 && tintOpacity <= 1),
       assert(sigma >= 0);
  final double sigma;
  final double tintOpacity;
  final int bands;
  final bool reverse;
  final Color? color;
  final Widget? child;
  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).scaffoldBackgroundColor;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: Column(
              children: [
                for (int i = 0; i < bands; i++)
                  Expanded(
                    child: _BlurBand(
                      sigma * (reverse ? (i + 1) / bands : 1 - i / bands),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: reverse ? Alignment.bottomCenter : Alignment.topCenter,
                  end: reverse ? Alignment.topCenter : Alignment.bottomCenter,
                  colors: [
                    c.withValues(alpha: tintOpacity),
                    c.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        ),
        child ?? const SizedBox.expand(),
      ],
    );
  }
}

class _BlurBand extends StatelessWidget {
  const _BlurBand(this.sigma);
  final double sigma;
  @override
  Widget build(BuildContext context) => sigma == 0
      ? const SizedBox.expand()
      : ClipRect(
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
            child: const SizedBox.expand(),
          ),
        );
}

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
  @override
  MiuixBounce applyTo(ScrollPhysics? ancestor) =>
      MiuixBounce(parent: buildParent(ancestor));
  @override
  double frictionFactor(double overscrollFraction) =>
      .47 * (1 - overscrollFraction) * (1 - overscrollFraction);
}
