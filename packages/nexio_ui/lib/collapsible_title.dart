part of 'nexio_ui.dart';

/// Large and compact title transitions for a collapsible app bar.
/// Supply the visible bar area without the status bar and any pinned tabs.
class NexioCollapsibleTitle extends StatefulWidget {
  const NexioCollapsibleTitle(
    this.title, {
    required this.collapsedFraction,
    this.compactInset = 70,
    this.toolbarHeight = 52,
    this.largeStyle,
    this.compactStyle,
    super.key,
  });

  final String title;
  final double collapsedFraction, compactInset, toolbarHeight;
  final TextStyle? largeStyle, compactStyle;

  @override
  State<NexioCollapsibleTitle> createState() => _TitleState();
}

class _TitleState extends State<NexioCollapsibleTitle>
    with SingleTickerProviderStateMixin {
  bool get compact => widget.collapsedFraction >= .45;
  late final animation = AnimationController(
    vsync: this,
    value: compact ? 1 : 0,
  );
  bool reduce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce) animation.value = compact ? 1 : 0;
  }

  @override
  void didUpdateWidget(NexioCollapsibleTitle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.collapsedFraction >= .45) == compact) return;
    final target = compact ? 1.0 : 0.0;
    if (reduce) {
      animation.value = target;
      return;
    }
    final omega = 2 * math.pi / (compact ? .30 : .15);
    animation.animateWith(
      SpringSimulation(
        SpringDescription.withDampingRatio(
          mass: 1,
          stiffness: omega * omega,
          ratio: 1,
        ),
        animation.value,
        target,
        animation.velocity,
        snapToEnd: true,
      ),
    );
  }

  @override
  void dispose() {
    animation.dispose();
    super.dispose();
  }

  Widget label(TextStyle style, double alpha, double blur) {
    final text = Text(
      widget.title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
    if (blur == 0) return text;
    return Opacity(
      opacity: alpha,
      child: ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fraction = widget.collapsedFraction.clamp(0.0, 1.0);
    final large = reduce
        ? (compact ? 0.0 : 1.0)
        : (1 - fraction * 2.5).clamp(0.0, 1.0);
    final color = Theme.of(context).colorScheme.onSurface;
    final height = widget.toolbarHeight;
    return Semantics(
      header: true,
      label: widget.title,
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (large > 0)
            PositionedDirectional(
              start: 28,
              end: 28,
              bottom: 6,
              child: label(
                widget.largeStyle ??
                    TextStyle(
                      color: color,
                      fontWeight: FontWeight.normal,
                      fontSize: 30,
                      height: 1.2,
                    ),
                large,
                reduce ? 0 : math.min(6.0, fraction * 24),
              ),
            ),
          Positioned(
            top: 0,
            left: widget.compactInset,
            right: widget.compactInset,
            height: height,
            child: AnimatedBuilder(
              animation: animation,
              builder: (context, _) {
                final value = animation.value;
                if (value == 0) return const SizedBox.shrink();
                return Transform.translate(
                  offset: Offset(0, 20 * (1 - value)),
                  child: Center(
                    child: label(
                      widget.compactStyle ??
                          TextStyle(
                            color: color,
                            fontWeight: FontWeight.w500,
                            fontSize: 19,
                            height: 1.2,
                          ),
                      value,
                      (1 - value) * 6,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
