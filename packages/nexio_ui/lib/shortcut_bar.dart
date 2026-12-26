part of 'nexio_ui.dart';

/// One icon in a [NexioShortcutBar]. The label is read out and shown on hover.
class NexioShortcut {
  const NexioShortcut(this.icon, this.label, this.onTap, {this.size = 26});
  final NexioSymbol icon;
  final String label;
  final VoidCallback onTap;
  final double size;
}

/// A compact row for a floating shortcut menu. Press, slide and release to
/// select an action. Moving off the panel or losing the pointer cancels it.
class NexioShortcutBar extends StatefulWidget {
  const NexioShortcutBar({super.key, required this.items, this.haptics = true})
    : assert(items.length > 0);

  final List<NexioShortcut> items;
  final bool haptics;

  static const double height = 57, _padding = 6;
  static double widthFor(int count) => count * 58.0 + _padding * 2;

  @override
  State<NexioShortcutBar> createState() => _ShortcutBarState();
}

class _ShortcutBarState extends State<NexioShortcutBar> {
  int? pointer, highlight, focused;
  int position = 0;

  void track(PointerEvent event) {
    if (event.pointer != pointer) return;
    final box = context.findRenderObject()! as RenderBox;
    final local = box.globalToLocal(event.position);
    int? index;
    if ((Offset.zero & box.size).contains(local)) {
      final x = Directionality.of(context) == TextDirection.rtl
          ? box.size.width - local.dx
          : local.dx;
      final count = widget.items.length;
      final slot =
          math.max(1, box.size.width - 2 * NexioShortcutBar._padding) / count;
      index = ((x - NexioShortcutBar._padding) / slot).floor().clamp(
        0,
        count - 1,
      );
    }
    if (highlight == index) return;
    if (index != null && widget.haptics) HapticFeedback.selectionClick();
    setState(() {
      highlight = index;
      if (index != null) position = index;
    });
  }

  void finish(PointerEvent event) {
    if (event.pointer != pointer) return;
    if (event is PointerUpEvent) track(event);
    final action = highlight;
    setState(() {
      pointer = highlight = null;
    });
    if (event is PointerUpEvent && action != null) {
      widget.items[action].onTap();
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 150);
    final active = pointer == null ? focused : highlight;
    return SizedBox(
      width: NexioShortcutBar.widthFor(items.length),
      height: NexioShortcutBar.height,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) {
          if (pointer != null || e.buttons & kPrimaryButton == 0) return;
          pointer = e.pointer;
          track(e);
        },
        onPointerMove: track,
        onPointerUp: finish,
        onPointerCancel: finish,
        child: Padding(
          padding: const EdgeInsets.all(NexioShortcutBar._padding),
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
                    items.length == 1
                        ? 0
                        : 2.0 * (active ?? position) / (items.length - 1) - 1,
                    0,
                  ),
                  child: FractionallySizedBox(
                    widthFactor: 1 / items.length,
                    heightFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: .09),
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (final (i, item) in items.indexed)
                    Expanded(
                      child: Semantics(
                        label: item.label,
                        button: true,
                        onTap: item.onTap,
                        child: FocusableActionDetector(
                          mouseCursor: SystemMouseCursors.click,
                          onShowFocusHighlight: (show) =>
                              setState(() => focused = show ? i : null),
                          actions: {
                            ActivateIntent: CallbackAction<ActivateIntent>(
                              onInvoke: (_) {
                                item.onTap();
                                return null;
                              },
                            ),
                          },
                          child: Tooltip(
                            message: item.label,
                            excludeFromSemantics: true,
                            triggerMode: TooltipTriggerMode.manual,
                            child: Center(
                              child: NexioIcon(item.icon, size: item.size),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
