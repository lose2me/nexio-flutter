part of 'nexio_ui.dart';

/// A search result is scoped to its destination pane. Increment [request]
/// to locate the same row again. The label is the localized row title.
class NexioPreferenceFocus extends InheritedWidget {
  const NexioPreferenceFocus({
    super.key,
    required this.title,
    required this.request,
    required super.child,
  });

  final String? title;
  final int request;

  static NexioPreferenceFocus? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NexioPreferenceFocus>();

  /// [NexioTile] calls this automatically. Use it for custom fields and sliders.
  static Widget mark(BuildContext context, String title, Widget child) {
    final focus = of(context);
    if (focus == null || focus.title != title) return child;
    return _Match(key: ValueKey(focus.request), child: child);
  }

  @override
  bool updateShouldNotify(NexioPreferenceFocus oldWidget) =>
      oldWidget.request != request || oldWidget.title != title;
}

class _Match extends StatefulWidget {
  const _Match({required super.key, required this.child});
  final Widget child;
  @override
  State<_Match> createState() => _MatchState();
}

class _MatchState extends State<_Match> with SingleTickerProviderStateMixin {
  late final AnimationController pulse;

  @override
  void initState() {
    super.initState();
    pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 840),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => locate());
  }

  Future<void> locate() async {
    if (!mounted) return;
    final reduce = MediaQuery.disableAnimationsOf(context);
    // The destination has already selected the correct pane. Walking up to
    // an outer NestedScrollView would start a second scroll that cancels
    // the one bringing this preference into view.
    await Scrollable.maybeOf(
      context,
      axis: Axis.vertical,
    )?.position.ensureVisible(
      context.findRenderObject()!,
      alignment: .42,
      duration: reduce ? Duration.zero : const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
    if (mounted && !reduce) pulse.forward();
  }

  @override
  void dispose() {
    pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    children: [
      widget.child,
      Positioned.fill(
        child: IgnorePointer(
          child: FadeTransition(
            opacity: pulse.drive(const _TwoPulses()),
            child: ColoredBox(
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: .09),
            ),
          ),
        ),
      ),
    ],
  );
}

class _TwoPulses extends Animatable<double> {
  const _TwoPulses();
  @override
  double transform(double t) => 0.5 - 0.5 * math.cos(4 * math.pi * t);
}
