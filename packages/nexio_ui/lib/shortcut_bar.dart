part of 'nexio_ui.dart';

/// An action in a [NexioShortcutBar]. A null callback disables the slot.
class NexioShortcut {
  const NexioShortcut(this.icon, this.label, this.onTap, {this.size = 26});
  final NexioSymbol icon;
  final String label;
  final VoidCallback? onTap;
  final double size;
}

/// Press, slide and release to select an action. Moving off the panel or
/// losing the pointer cancels it. Use [showLabels] for a floating edit bar.
class NexioShortcutBar extends StatefulWidget {
  const NexioShortcutBar({
    super.key,
    required this.items,
    this.haptics = true,
    this.showLabels = false,
    this.surfaceBuilder,
  }) : assert(items.length > 0);

  final List<NexioShortcut> items;
  final bool haptics, showLabels;

  /// Wraps the row in a surface that moves with it, e.g. a glass capsule.
  final Widget Function(BuildContext, Widget)? surfaceBuilder;

  static const double height = 57, _padding = 6;
  static double widthFor(int count) => count * 58.0 + _padding * 2;

  @override
  State<NexioShortcutBar> createState() => _ShortcutBarState();
}

class _ShortcutBarState extends State<NexioShortcutBar>
    with SingleTickerProviderStateMixin {
  static final _spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 300,
  );
  late final AnimationController drift;
  int? pointer, highlight, focused;
  int position = 0;
  double down = 0;

  EdgeInsets get padding => widget.showLabels
      ? const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5)
      : const EdgeInsets.all(NexioShortcutBar._padding);

  @override
  void initState() {
    super.initState();
    drift = AnimationController.unbounded(vsync: this);
  }

  @override
  void dispose() {
    drift.dispose();
    super.dispose();
  }

  void begin(PointerDownEvent e) {
    if (pointer != null || e.buttons & kPrimaryButton == 0) return;
    pointer = e.pointer;
    down = e.localPosition.dx;
    track(e);
  }

  void track(PointerEvent event) {
    if (event.pointer != pointer) return;
    final box = context.findRenderObject()! as RenderBox;
    final local = event.localPosition;
    if (widget.showLabels && !MediaQuery.disableAnimationsOf(context)) {
      final dx = local.dx - down;
      final fraction = (dx.abs() / box.size.width).clamp(0.0, 1.0);
      drift.value = 4 * dx.sign * Curves.easeOut.transform(fraction);
    }
    int? index;
    if ((Offset.zero & box.size).contains(local)) {
      final x = Directionality.of(context) == TextDirection.rtl
          ? box.size.width - local.dx
          : local.dx;
      final items = widget.items;
      final slot =
          math.max(1, box.size.width - padding.horizontal) / items.length;
      final hit = ((x - padding.left) / slot).floor().clamp(
        0,
        items.length - 1,
      );
      if (items[hit].onTap != null) index = hit;
    }
    if (highlight == index) return;
    if (index != null && widget.haptics && event is PointerMoveEvent) {
      HapticFeedback.selectionClick();
    }
    setState(() {
      highlight = index;
      if (index != null) position = index;
    });
  }

  void finish(PointerEvent event) {
    if (event.pointer != pointer) return;
    if (event is PointerUpEvent) track(event);
    if (drift.value != 0) {
      drift.animateWith(
        SpringSimulation(_spring, drift.value, 0, 0, snapToEnd: true),
      );
    }
    final action = highlight;
    setState(() => pointer = highlight = null);
    if (event is PointerUpEvent && action != null) {
      widget.items[action].onTap?.call();
    }
  }

  Widget button(int index, NexioShortcut item) {
    final enabled = item.onTap != null;
    final color = widget.showLabels
        ? Theme.of(context).colorScheme.onSurface
        : IconTheme.of(context).color ??
              Theme.of(context).colorScheme.onSurface;
    final ink = enabled ? color : color.withValues(alpha: .38);
    final icon = NexioIcon(item.icon, size: item.size, color: ink);
    return Expanded(
      child: Semantics(
        label: item.label,
        button: true,
        enabled: enabled,
        onTap: item.onTap,
        child: FocusableActionDetector(
          enabled: enabled,
          mouseCursor: enabled
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          onShowFocusHighlight: (show) =>
              setState(() => focused = show ? index : null),
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                item.onTap?.call();
                return null;
              },
            ),
          },
          child: Tooltip(
            message: item.label,
            excludeFromSemantics: true,
            triggerMode: TooltipTriggerMode.manual,
            child: Center(
              child: widget.showLabels
                  ? ExcludeSemantics(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          icon,
                          const SizedBox(height: 2),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                item.label,
                                style: TextStyle(color: ink, fontSize: 11),
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : icon,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final duration = reduce ? Duration.zero : const Duration(milliseconds: 150);
    final active = pointer == null ? focused : highlight;
    final index = (active ?? position).clamp(0, items.length - 1);
    final theme = Theme.of(context);
    final label = widget.showLabels;
    final content = Padding(
      padding: padding,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedOpacity(
            duration: duration,
            opacity: active == null ? 0 : 1,
            child: AnimatedAlign(
              duration: duration,
              curve: Curves.easeOutCubic,
              alignment: AlignmentDirectional(
                items.length == 1 ? 0 : 2.0 * index / (items.length - 1) - 1,
                0,
              ),
              child: FractionallySizedBox(
                widthFactor: 1 / items.length,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurface.withValues(
                      alpha: label
                          ? (theme.brightness == Brightness.dark ? .10 : .06)
                          : .09,
                    ),
                    borderRadius: BorderRadius.circular(label ? 25 : 14),
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: [for (final (i, item) in items.indexed) button(i, item)],
          ),
        ],
      ),
    );
    final surface = widget.surfaceBuilder?.call(context, content) ?? content;
    return SizedBox(
      width: label ? double.infinity : NexioShortcutBar.widthFor(items.length),
      height: label ? 56 : NexioShortcutBar.height,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: begin,
        onPointerMove: track,
        onPointerUp: finish,
        onPointerCancel: finish,
        child: !label || reduce
            ? surface
            : AnimatedBuilder(
                animation: drift,
                builder: (_, child) => Transform.translate(
                  offset: Offset(drift.value, 0),
                  child: child,
                ),
                child: AnimatedScale(
                  duration: duration,
                  curve: Curves.fastOutSlowIn,
                  scale: highlight == null ? 1 : 1.02,
                  child: surface,
                ),
              ),
      ),
    );
  }
}
