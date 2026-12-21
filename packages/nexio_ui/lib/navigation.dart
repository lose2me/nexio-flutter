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
/// page units. A drag previews a selection without moving the page itself.
class NexioBar extends StatefulWidget {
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
  State<NexioBar> createState() => _BarState();
}

class _BarState extends State<NexioBar> with SingleTickerProviderStateMixin {
  bool get vertical => widget.direction == Axis.vertical;
  bool get reversed =>
      !vertical && Directionality.of(context) == TextDirection.rtl;
  int get last => widget.items.length - 1;

  // A local drag overrides the page animation until it settles on release.
  late final AnimationController motion;

  @override
  void initState() {
    super.initState();
    motion = AnimationController.unbounded(
      value: widget.index.toDouble(),
      vsync: this,
    );
  }

  double? drag;
  int? released;

  void animate(double target) {
    if (MediaQuery.disableAnimationsOf(context)) {
      motion.value = target;
    } else {
      motion.animateTo(
        target,
        duration: const Duration(milliseconds: 290),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void didUpdateWidget(NexioBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length ||
        oldWidget.direction != widget.direction) {
      drag = null;
      released = null;
      motion.value = widget.index.toDouble();
    } else if (oldWidget.index != widget.index) {
      if (released != widget.index) {
        drag = null;
        released = null;
        animate(widget.index.toDouble());
      }
    }
  }

  @override
  void dispose() {
    motion.dispose();
    super.dispose();
  }

  void preview(Offset local) {
    final pixel = vertical ? local.dy : local.dx;
    final page = pixel / widget.itemExtent - .5;
    setState(() {
      released = null;
      drag = (reversed ? last - page : page).clamp(0, last).toDouble();
    });
  }

  void finish([DragEndDetails? details]) {
    if (drag == null) return;
    final speed = (details?.primaryVelocity ?? 0) * (reversed ? -1 : 1);
    final target = details == null
        ? widget.index
        : (drag! + speed.clamp(-900, 900) * .08 / widget.itemExtent)
              .round()
              .clamp(0, last);
    setState(() {
      motion.value = drag!;
      released = target;
      drag = null;
    });
    animate(target.toDouble());
    if (target != widget.index) {
      widget.onSelected(target);
      // A controlled parent may decline the selection.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && released == target && widget.index != target) {
          setState(() => released = widget.index);
          animate(widget.index.toDouble());
        }
      });
    }
  }

  Widget item(int i, Color ink) {
    final selected = i == widget.index;
    return Expanded(
      child: Semantics(
        selected: selected,
        child: NexioPress(
          onTap: () => widget.onSelected(i),
          child:
              widget.itemBuilder?.call(context, widget.items[i], selected) ??
              Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      NexioIcon(widget.items[i].icon, size: 24, color: ink),
                      const SizedBox(height: 1),
                      Text(
                        widget.items[i].label,
                        maxLines: 1,
                        textScaler: MediaQuery.textScalerOf(
                          context,
                        ).clamp(maxScaleFactor: 1.25),
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.25,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final length = widget.itemExtent * widget.items.length;
    final position = widget.position;
    final clock = (drag != null || released != null || position == null)
        ? motion
        : position;
    return GestureDetector(
      excludeFromSemantics: true,
      onHorizontalDragStart: vertical ? null : (e) => preview(e.localPosition),
      onHorizontalDragUpdate: vertical ? null : (e) => preview(e.localPosition),
      onHorizontalDragEnd: vertical ? null : finish,
      onHorizontalDragCancel: vertical ? null : finish,
      onVerticalDragStart: vertical ? (e) => preview(e.localPosition) : null,
      onVerticalDragUpdate: vertical ? (e) => preview(e.localPosition) : null,
      onVerticalDragEnd: vertical ? finish : null,
      onVerticalDragCancel: vertical ? finish : null,
      child: Listener(
        // The drag arena can treat a pointer cancellation as a zero-speed release.
        onPointerCancel: (_) => finish(),
        child: SizedBox(
          width: vertical ? widget.thickness : length,
          height: vertical ? length : widget.thickness,
          child: Stack(
            children: [
              AnimatedBuilder(
                animation: clock,
                builder: (_, child) {
                  final f = (drag ?? clock.value).clamp(0, last);
                  final offset = last == 0 ? 0.0 : f * 2 / last - 1;
                  return Align(
                    alignment: vertical
                        ? Alignment(0, offset)
                        : AlignmentDirectional(offset, 0),
                    child: child,
                  );
                },
                child: AnimatedScale(
                  scale: drag == null ? 1 : 1.07,
                  duration: const Duration(milliseconds: 135),
                  child: Container(
                    key: widget.indicatorKey,
                    margin: const EdgeInsets.all(4),
                    width: vertical
                        ? widget.thickness - 8
                        : widget.itemExtent - 4,
                    height: vertical
                        ? widget.itemExtent - 8
                        : widget.thickness - 8,
                    decoration: BoxDecoration(
                      color: ink.withValues(
                        alpha: theme.brightness == Brightness.dark ? .15 : .065,
                      ),
                      borderRadius: BorderRadius.circular(
                        math.min(widget.itemExtent, widget.thickness) / 2,
                      ),
                    ),
                  ),
                ),
              ),
              Flex(
                direction: widget.direction,
                children: [
                  for (int i = 0; i <= last; i++)
                    item(i, ink.withValues(alpha: .88)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
