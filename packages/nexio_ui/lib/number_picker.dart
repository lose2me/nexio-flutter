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

/// A vertical, finite or looping number wheel with large centred text.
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
    this.haptics = true,
  }) : assert(itemHeight > 0 && visibleItems > 0 && visibleItems % 2 == 1);
  final NexioPickerController controller;
  final String Function(int)? format;
  final ValueChanged<int>? onChanged;
  final String? label;
  final TextStyle? textStyle;
  final double itemHeight;
  final int visibleItems;
  final bool haptics;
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
    void move(int delta) => wheel._move(delta, reduce: reduce);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowDown): () => move(1),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => move(-1),
      },
      child: FocusableActionDetector(
        onShowFocusHighlight: (value) => setState(() => focused = value),
        child: Semantics(
          label: widget.label,
          value: text(wheel.value),
          increasedValue: wheel._canMove(1)
              ? text(wheel.at(wheel.index + 1))
              : null,
          decreasedValue: wheel._canMove(-1)
              ? text(wheel.at(wheel.index - 1))
              : null,
          onIncrease: wheel._canMove(1) ? () => move(1) : null,
          onDecrease: wheel._canMove(-1) ? () => move(-1) : null,
          excludeSemantics: true,
          child: SizedBox(
            height: widget.itemHeight * widget.visibleItems,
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
              child: ListWheelScrollView.useDelegate(
                controller: wheel,
                itemExtent: widget.itemHeight,
                physics: const FixedExtentScrollPhysics(),
                diameterRatio: 4,
                magnification: 1.135,
                useMagnifier: true,
                overAndUnderCenterOpacity: .20,
                onSelectedItemChanged: (i) {
                  if (widget.haptics) HapticFeedback.selectionClick();
                  setState(() {});
                  widget.onChanged?.call(wheel.at(i));
                },
                childDelegate: ListWheelChildBuilderDelegate(
                  childCount: wheel.wrap && wheel.length > 1
                      ? null
                      : wheel.length,
                  builder: (context, index) => Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        text(wheel.at(index)),
                        style: font,
                        maxLines: 1,
                      ),
                    ),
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
