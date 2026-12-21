// Port of NexioSchedule's PagerPageIndicator.
part of 'nexio_ui.dart';

/// The active capsule stretches continuously between neighbouring pages.
/// Supply the fractional position from a PageController or an animation.
class NexioPageIndicator extends StatelessWidget {
  const NexioPageIndicator({
    super.key,
    required this.labels,
    required this.position,
    required this.onSelected,
    this.haptics = true,
  });

  final List<String> labels;
  final double position;
  final ValueChanged<int> onSelected;
  final bool haptics;

  @override
  Widget build(BuildContext context) {
    if (labels.length <= 1) return const SizedBox.shrink();
    final page = position.clamp(0.0, labels.length - 1.0);
    final colors = Theme.of(context).colorScheme;
    final muted = colors.onSurface.withValues(alpha: .12);
    Widget dot(int index) {
      final weight = 1 - (page - index).abs().clamp(0.0, 1.0);
      final selected = index == page.round();
      return Semantics(
        selected: selected,
        child: Tooltip(
          message: labels[index],
          excludeFromSemantics: true,
          child: NexioPress(
            label: labels[index],
            onTap: () {
              if (selected) return;
              if (haptics) HapticFeedback.selectionClick();
              onSelected(index);
            },
            child: SizedBox(
              width: 12 + 12 * weight,
              height: 32,
              child: Center(
                child: Container(
                  width: 6 + 12 * weight,
                  height: 6,
                  decoration: ShapeDecoration(
                    shape: const StadiumBorder(),
                    color: Color.lerp(muted, colors.primary, weight),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [for (int i = 0; i < labels.length; i++) dot(i)],
    );
  }
}
