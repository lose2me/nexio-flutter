part of 'nexio_ui.dart';

/// A one-based choice grid. Tap a cell to toggle it, or hold and slide to
/// extend a range. A short vertical gesture still scrolls a surrounding list.
class NexioRangeGrid extends StatefulWidget {
  const NexioRangeGrid({
    super.key,
    required this.count,
    required this.columns,
    required this.label,
    required this.selection,
    required this.onChanged,
    this.multiple = true,
    this.fixedAnchor,
    this.enabled,
    this.haptics = true,
  }) : assert(count > 0),
       assert(columns > 0),
       assert(
         fixedAnchor == null ||
             multiple && fixedAnchor >= 1 && fixedAnchor <= count,
       );

  final int count, columns;
  final String Function(int value) label;
  final Set<int> selection;
  final ValueChanged<Set<int>> onChanged;
  final bool multiple, haptics;

  /// With a fixed anchor taps and drags move just the opposite end of a range.
  final int? fixedAnchor;
  final bool Function(int value)? enabled;

  @override
  State<NexioRangeGrid> createState() => _NexioRangeGridState();
}

class _NexioRangeGridState extends State<NexioRangeGrid> {
  static const gap = 6.0, height = 32.0;
  Set<int> original = {};
  int? anchor, last;

  @override
  void didUpdateWidget(NexioRangeGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.count != oldWidget.count ||
        widget.columns != oldWidget.columns ||
        widget.multiple != oldWidget.multiple ||
        widget.fixedAnchor != oldWidget.fixedAnchor) {
      anchor = null;
    }
  }

  bool enabled(int index) => widget.enabled?.call(index) ?? true;

  void tap(int value) {
    final fixed = widget.fixedAnchor;
    if (fixed != null) {
      widget.onChanged({
        for (int i = math.min(fixed, value); i <= math.max(fixed, value); i++)
          i,
      });
      return;
    }
    if (!widget.multiple) {
      if (!widget.selection.contains(value)) widget.onChanged({value});
      return;
    }
    final updated = {...widget.selection};
    if (!updated.remove(value)) updated.add(value);
    widget.onChanged(updated);
  }

  int? cell(Offset position, double width) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final x = rtl ? width - position.dx : position.dx;
    final col = ((x + gap / 2) * widget.columns / (width + gap)).floor();
    final row = ((position.dy + gap / 2) / (height + gap)).floor();
    final index = row * widget.columns + col + 1;
    if (col < 0 || col >= widget.columns || row < 0 || index > widget.count) {
      return null;
    }
    return enabled(index) ? index : null;
  }

  void begin(Offset position, double width) {
    anchor = last = cell(position, width);
    if (anchor == null) return;
    original = {...widget.selection};
    if (widget.fixedAnchor != null) tap(anchor!);
    if (widget.haptics) HapticFeedback.mediumImpact();
  }

  void slide(Offset position, double width) {
    final a = anchor;
    if (a == null) return;
    final end = cell(position, width);
    if (end == null || end == last) return;
    last = end;
    if (widget.haptics && (a != end || widget.fixedAnchor != null)) {
      HapticFeedback.selectionClick();
    }
    if (widget.fixedAnchor != null) return tap(end);
    widget.onChanged({
      ...original,
      if (a != end)
        for (int i = math.min(a, end); i <= math.max(a, end); i++) i,
    });
  }

  Widget choice(int value) {
    if (value > widget.count) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final active = widget.selection.contains(value);
    final available = enabled(value);
    final dark = scheme.brightness == Brightness.dark;
    return Semantics(
      selected: active,
      enabled: available,
      child: NexioPress(
        onTap: available ? () => tap(value) : null,
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 150),
          height: height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active
                ? scheme.primary
                : scheme.onSurface.withValues(alpha: dark ? .12 : .055),
            borderRadius: BorderRadius.circular(10),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              widget.label(value),
              style: TextStyle(
                fontSize: 14,
                color: active
                    ? scheme.onPrimary
                    : scheme.onSurface.withValues(alpha: available ? .63 : .26),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, box) {
        final grid = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (
              int first = 1;
              first <= widget.count;
              first += widget.columns
            ) ...[
              if (first > 1) const SizedBox(height: gap),
              Row(
                children: [
                  for (int col = 0; col < widget.columns; col++) ...[
                    if (col > 0) const SizedBox(width: gap),
                    Expanded(child: choice(first + col)),
                  ],
                ],
              ),
            ],
          ],
        );
        if (!widget.multiple) return grid;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onLongPressStart: (details) =>
              begin(details.localPosition, box.maxWidth),
          onLongPressMoveUpdate: (details) =>
              slide(details.localPosition, box.maxWidth),
          onLongPressEnd: (_) => anchor = null,
          onLongPressCancel: () {
            if (anchor != null &&
                (last != anchor || widget.fixedAnchor != null)) {
              widget.onChanged({...original});
            }
            anchor = null;
          },
          child: grid,
        );
      },
    );
  }
}
