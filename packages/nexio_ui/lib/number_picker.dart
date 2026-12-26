part of 'nexio_ui.dart';

/// Value and scroll position for a single [NexioNumberPicker].
///
/// Read [value] when confirming a choice. This reads the row nearest the
/// centre even during a fling, before the selected-item notification arrives.
class NexioPickerController extends FixedExtentScrollController {
  NexioPickerController({
    this.min = 0,
    required this.max,
    int? initial,
    this.wrap = false,
  }) : assert(max >= min),
       super(
         initialItem: (initial ?? min).clamp(min, max) - min,
         keepScrollOffset: false,
       );

  final int min, max;
  final bool wrap;
  int get length => max - min + 1;
  int get index => hasClients ? selectedItem : initialItem;
  int get value => at(index);
  int at(int row) => min + (wrap ? row % length : row.clamp(0, length - 1));

  void jumpToValue(int target) {
    final item = target.clamp(min, max) - min;
    if (!wrap) {
      jumpToItem(item);
      return;
    }
    final cycle = (index / length).floor();
    jumpToItem(cycle * length + item);
  }

  bool _canMove(int delta) =>
      length > 1 && (wrap || (value + delta >= min && value + delta <= max));

  void _move(int delta, {required bool reduce}) {
    if (!_canMove(delta)) return;
    if (reduce) {
      jumpToItem(index + delta);
    } else {
      animateToItem(
        index + delta,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
      );
    }
  }
}

/// A finite or looping number wheel. Horizontal wheels divide the available
/// width into [visibleItems] cells while [itemHeight] sets the row height.
class NexioNumberPicker extends StatefulWidget {
  const NexioNumberPicker({
    super.key,
    required this.controller,
    this.format,
    this.onChanged,
    this.label,
    this.textStyle,
    this.itemHeight = 60,
    this.visibleItems = 3,
    this.axis = Axis.vertical,
    this.haptics = true,
    this.enabled = true,
  }) : assert(itemHeight > 0 && visibleItems > 0 && visibleItems % 2 == 1);
  final NexioPickerController controller;
  final String Function(int)? format;
  final ValueChanged<int>? onChanged;
  final String? label;
  final TextStyle? textStyle;
  final double itemHeight;
  final int visibleItems;
  final Axis axis;
  final bool haptics, enabled;
  @override
  State<NexioNumberPicker> createState() => _NumberPickerState();
}

class _NumberPickerState extends State<NexioNumberPicker> {
  bool focused = false;
  String text(int number) => widget.format?.call(number) ?? '$number';
  @override
  Widget build(BuildContext context) {
    final wheel = widget.controller;
    final font =
        widget.textStyle ??
        TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.onSurface,
        );
    final reduce = MediaQuery.disableAnimationsOf(context);
    bool canMove(int delta) => widget.enabled && wheel._canMove(delta);
    void move(int delta) {
      if (widget.enabled) wheel._move(delta, reduce: reduce);
    }

    final horizontal = widget.axis == Axis.horizontal;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final turn = horizontal ? (rtl ? 1 : -1) : 0;
    Widget orient(int turns, Widget child) =>
        turns == 0 ? child : RotatedBox(quarterTurns: turns, child: child);
    Widget list(double extent) => orient(
      turn,
      ListWheelScrollView.useDelegate(
        controller: wheel,
        itemExtent: extent,
        physics: widget.enabled
            ? const FixedExtentScrollPhysics()
            : const NeverScrollableScrollPhysics(),
        diameterRatio: 4,
        magnification: 1.135,
        useMagnifier: true,
        overAndUnderCenterOpacity: .20,
        onSelectedItemChanged: (i) {
          if (!widget.enabled) return;
          if (widget.haptics) HapticFeedback.selectionClick();
          setState(() {});
          widget.onChanged?.call(wheel.at(i));
        },
        childDelegate: ListWheelChildBuilderDelegate(
          childCount: wheel.wrap && wheel.length > 1 ? null : wheel.length,
          builder: (context, index) => orient(
            -turn,
            Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(text(wheel.at(index)), style: font, maxLines: 1),
              ),
            ),
          ),
        ),
      ),
    );

    return CallbackShortcuts(
      bindings: {
        if (horizontal) ...{
          const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
              move(rtl ? -1 : 1),
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
              move(rtl ? 1 : -1),
        } else ...{
          const SingleActivator(LogicalKeyboardKey.arrowDown): () => move(1),
          const SingleActivator(LogicalKeyboardKey.arrowUp): () => move(-1),
        },
      },
      child: FocusableActionDetector(
        enabled: widget.enabled,
        onShowFocusHighlight: (value) => setState(() => focused = value),
        child: Semantics(
          enabled: widget.enabled,
          label: widget.label,
          value: text(wheel.value),
          increasedValue: canMove(1) ? text(wheel.at(wheel.index + 1)) : null,
          decreasedValue: canMove(-1) ? text(wheel.at(wheel.index - 1)) : null,
          onIncrease: canMove(1) ? () => move(1) : null,
          onDecrease: canMove(-1) ? () => move(-1) : null,
          excludeSemantics: true,
          child: Opacity(
            opacity: widget.enabled ? 1 : .26,
            child: SizedBox(
              height: horizontal
                  ? widget.itemHeight
                  : widget.itemHeight * widget.visibleItems,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: focused
                      ? Border.all(
                          width: 2,
                          color: Theme.of(context).colorScheme.primary,
                        )
                      : null,
                ),
                child: horizontal
                    ? LayoutBuilder(
                        builder: (context, box) {
                          final width = box.hasBoundedWidth
                              ? box.maxWidth
                              : widget.itemHeight * widget.visibleItems;
                          return SizedBox(
                            width: width,
                            child: list(width / widget.visibleItems),
                          );
                        },
                      )
                    : list(widget.itemHeight),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
