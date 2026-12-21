part of 'nexio_ui.dart';

/// Conditional content inside a card. The subtree is built on demand, kept
/// through the exit, and released when completely collapsed.
class NexioCardExpand extends StatefulWidget {
  const NexioCardExpand({
    super.key,
    required this.visible,
    required this.builder,
    this.alignment = Alignment.topCenter,
    this.fade = true,
  });

  final bool visible, fade;
  final AlignmentGeometry alignment;
  final WidgetBuilder builder;

  @override
  State<NexioCardExpand> createState() => _CardExpandState();
}

class _CardExpandState extends State<NexioCardExpand>
    with TickerProviderStateMixin {
  static final _spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 400,
    ratio: .9,
  );
  late final height = AnimationController(vsync: this, value: target);
  late final clarity = AnimationController(vsync: this, value: target);
  late final alpha = AnimationController(vsync: this, value: target);
  late final anim = Listenable.merge([height, clarity, alpha]);
  double get target => widget.visible ? 1 : 0;
  bool reduced = false;

  void snap() => height.value = alpha.value = clarity.value = target;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    reduced = MediaQuery.disableAnimationsOf(context);
    if (reduced) snap();
  }

  @override
  void didUpdateWidget(NexioCardExpand oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.visible == widget.visible) return;
    if (reduced) return snap();
    height.animateWith(
      SpringSimulation(
        _spring,
        height.value,
        target,
        height.velocity,
        snapToEnd: true,
      ),
    );
    clarity.animateTo(
      target,
      duration: Duration(milliseconds: widget.visible ? 420 : 160),
      curve: Curves.fastOutSlowIn,
    );
    alpha.animateTo(
      target,
      duration: const Duration(milliseconds: 180),
      curve: Curves.fastOutSlowIn,
    );
  }

  @override
  void dispose() {
    height.dispose();
    clarity.dispose();
    alpha.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: anim,
    child: Builder(builder: widget.builder),
    builder: (context, child) {
      if (!widget.visible && !height.isAnimating)
        return const SizedBox.shrink();
      final sigma = 12 * (1 - clarity.value);
      return IgnorePointer(
        ignoring: !widget.visible,
        child: ExcludeSemantics(
          excluding: !widget.visible,
          child: ClipRect(
            clipBehavior: height.isAnimating ? Clip.hardEdge : Clip.none,
            child: Align(
              heightFactor: height.value,
              alignment: widget.alignment,
              child: Opacity(
                opacity: widget.fade ? alpha.value : 1,
                child: ImageFiltered(
                  enabled: sigma > .01,
                  imageFilter: ui.ImageFilter.blur(
                    sigmaX: sigma,
                    sigmaY: sigma,
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
