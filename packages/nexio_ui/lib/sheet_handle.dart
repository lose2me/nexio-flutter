part of 'nexio_ui.dart';

/// A press-responsive grip. The surrounding sheet owns the drag gesture.
class NexioSheetHandle extends StatefulWidget {
  const NexioSheetHandle({super.key, this.color});

  final Color? color;

  @override
  State<NexioSheetHandle> createState() => _NexioSheetHandleState();
}

class _NexioSheetHandleState extends State<NexioSheetHandle> {
  int contacts = 0;

  void down(PointerDownEvent event) {
    if (++contacts == 1) setState(() {});
  }

  void release(PointerEvent event) {
    if (--contacts == 0) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final pressed = contacts > 0;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final ink = widget.color ?? Theme.of(context).colorScheme.onSurface;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: down,
      onPointerUp: release,
      onPointerCancel: release,
      child: SizedBox(
        height: 22,
        child: Center(
          child: AnimatedScale(
            scale: pressed && !reduce ? 1.04 : 1,
            duration: reduce
                ? Duration.zero
                : Duration(milliseconds: pressed ? 100 : 150),
            curve: Curves.fastOutSlowIn,
            child: Container(
              width: 45,
              height: 4,
              decoration: ShapeDecoration(
                color: ink.withValues(alpha: pressed ? .35 : .20),
                shape: const StadiumBorder(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
