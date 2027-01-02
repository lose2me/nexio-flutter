part of 'nexio_ui.dart';

@immutable
class NexioBarItem {
  const NexioBarItem(this.icon, this.label);

  final NexioSymbol icon;
  final String label;
}

/// A sliding tab indicator for a bottom bar or a navigation rail.
///
/// The background is left to the caller so the same control can be placed
/// on a translucent surface. [position] may follow a page animation, in
/// page units. Contact and dragging preview a tab. Only release selects it.
class NexioBar extends StatelessWidget {
  const NexioBar({
    super.key,
    required this.items,
    required this.index,
    required this.onSelected,
    this.position,
    this.direction = Axis.horizontal,
    this.itemExtent = 76,
    this.thickness = 56,
    this.indicatorKey,
    this.itemBuilder,
  }) : assert(items.length > 0),
       assert(index >= 0 && index < items.length),
       assert(itemExtent >= 44 && thickness >= 44);

  final List<NexioBarItem> items;
  final int index;
  final ValueChanged<int> onSelected;
  final Animation<double>? position;
  final Axis direction;
  final double itemExtent, thickness;
  final Key? indicatorKey;

  /// Replace the icon and label layout without losing drag, focus or
  /// selected-state semantics, for example in an expanded tablet rail.
  final Widget Function(BuildContext, NexioBarItem, bool)? itemBuilder;

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface.withValues(alpha: .8);
    return _CapsuleStrip(
      index: index,
      direction: direction,
      extent: itemExtent,
      thickness: thickness,
      position: position,
      onSelected: onSelected,
      indicatorKey: indicatorKey,
      labelAt: (i) => items[i].label,
      children: [
        for (final (i, item) in items.indexed)
          itemBuilder?.call(context, item, i == index) ??
              Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      NexioIcon(item.icon, size: 24, color: ink),
                      const SizedBox(height: 2),
                      Text(
                        item.label,
                        maxLines: 1,
                        textScaler: MediaQuery.textScalerOf(
                          context,
                        ).clamp(maxScaleFactor: 1.25),
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.45,
                          leadingDistribution: TextLeadingDistribution.even,
                          color: ink,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ],
    );
  }
}

/// A controlled segmented switch. A tap previews on contact and selects on
/// release. A vertical scroll cancels the preview without changing the form.
class NexioSegmentedControl extends StatelessWidget {
  const NexioSegmentedControl({
    super.key,
    required this.options,
    required this.index,
    required this.onSelected,
    this.icons = const [],
    this.color,
    this.haptics = true,
    this.indicatorKey,
  }) : assert(options.length > 0),
       assert(index >= 0 && index < options.length),
       assert(icons.length == 0 || icons.length == options.length);

  final List<String> options;
  final int index;
  final ValueChanged<int> onSelected;
  final List<IconData> icons;
  final Color? color;
  final bool haptics;
  final Key? indicatorKey;

  /// Full height including the 4dp inset on each edge, for pinned headers.
  static double heightOf(BuildContext context) =>
      math.max(34.0, MediaQuery.textScalerOf(context).scale(14) * 1.4 + 14) + 8;
  @override
  Widget build(BuildContext context) {
    final height = heightOf(context) - 8;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: ShapeDecoration(
        color: color ?? Theme.of(context).cardColor,
        shape: const StadiumBorder(),
      ),
      child: LayoutBuilder(
        builder: (context, box) => _CapsuleStrip(
          index: index,
          extent: box.maxWidth / options.length,
          thickness: height,
          segmented: true,
          indicatorKey: indicatorKey,
          onSelected: (i) {
            if (i == index) return;
            if (haptics) HapticFeedback.selectionClick();
            onSelected(i);
          },
          children: [
            for (final (i, option) in options.indexed)
              Center(
                child: icons.isEmpty
                    ? Text(
                        option,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      )
                    : Icon(icons[i], size: 20, semanticLabel: option),
              ),
          ],
        ),
      ),
    );
  }
}
