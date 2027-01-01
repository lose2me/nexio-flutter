part of 'nexio_ui.dart';

/// A shared spring for the blur, glass buttons and shadow in a pinned bar.
/// Wrap each vertical viewport in [NexioTopBarScroll], and drive the layers
/// with [progressOf] without rebuilding the viewport when the value changes.
class NexioTopBarMaterial extends StatefulWidget {
  const NexioTopBarMaterial({
    super.key,
    required this.child,
    this.threshold = 10,
    this.backgroundOffset = 0,
  }) : assert(threshold >= 0);

  final Widget child;
  final double threshold;

  /// Scroll offset of a list temporarily covered by another viewport.
  /// The bar stays raised while either the list or the overlay is scrolled.
  final double backgroundOffset;

  static Animation<double> progressOf(BuildContext context) =>
      _TopBarScope.of(context)?.progress.view ?? kAlwaysDismissedAnimation;

  @override
  State<NexioTopBarMaterial> createState() => _TopBarState();
}

class _TopBarScope extends InheritedWidget {
  const _TopBarScope(this.state, {required super.child});
  final _TopBarState state;
  static _TopBarState? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_TopBarScope>()?.state;
  @override
  bool updateShouldNotify(_TopBarScope oldWidget) => state != oldWidget.state;
}

class _TopBarState extends State<NexioTopBarMaterial>
    with SingleTickerProviderStateMixin {
  late final AnimationController progress;

  @override
  void initState() {
    super.initState();
    progress = AnimationController(vsync: this);
  }

  final positions = <Object, double>{};
  bool? visible;
  bool reduce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce && progress.isAnimating) {
      progress.value = visible == true ? 1 : 0;
    }
  }

  @override
  void didUpdateWidget(NexioTopBarMaterial oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.threshold != widget.threshold ||
        oldWidget.backgroundOffset != widget.backgroundOffset) {
      settle();
    }
  }

  void update(Object source, double? pixels) {
    if (!mounted) return;
    if (pixels == null) {
      if (positions.remove(source) == null) return;
    } else {
      positions[source] = pixels;
    }
    settle();
  }

  void settle() {
    final next =
        widget.backgroundOffset > widget.threshold ||
        positions.values.any((v) => v > widget.threshold);
    if (next == visible) return;
    final initial = visible == null;
    visible = next;
    final target = next ? 1.0 : 0.0;
    if (initial || reduce) {
      progress.value = target;
      return;
    }
    final omega = 2 * math.pi / (next ? .6 : .4);
    progress.animateWith(
      SpringSimulation(
        SpringDescription.withDampingRatio(
          mass: 1,
          stiffness: omega * omega,
          ratio: 1,
        ),
        progress.value,
        target,
        progress.velocity,
        snapToEnd: true,
      ),
    );
  }

  @override
  void dispose() {
    progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _TopBarScope(this, child: widget.child);
}

/// Connect the nearest vertical viewport to the enclosing pinned bar. A
/// cached page can stay mounted with [active] set to false. Side-by-side
/// lists may both be active, and the bar stays visible while either scrolls.
class NexioTopBarScroll extends StatefulWidget {
  const NexioTopBarScroll({super.key, required this.child, this.active = true});
  final Widget child;
  final bool active;
  @override
  State<NexioTopBarScroll> createState() => _TopBarScrollState();
}

class _TopBarScrollState extends State<NexioTopBarScroll> {
  _TopBarState? owner;
  double? pixels;

  void refresh() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) owner?.update(this, widget.active ? pixels : null);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = _TopBarScope.of(context);
    if (next != owner) {
      detach();
      owner = next;
      refresh();
    }
  }

  @override
  void didUpdateWidget(NexioTopBarScroll oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active != oldWidget.active) refresh();
  }

  void detach() {
    final previous = owner;
    if (previous == null) return;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => previous.update(this, null),
    );
    owner = null;
  }

  @override
  void dispose() {
    detach();
    super.dispose();
  }

  bool report(ScrollMetrics m, int depth) {
    if (depth == 0 && m.axis == Axis.vertical && m.extentBefore != pixels) {
      pixels = m.extentBefore;
      if (widget.active) owner?.update(this, pixels);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollMetricsNotification>(
        onNotification: (n) => report(n.metrics, n.depth),
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) => report(n.metrics, n.depth),
          child: widget.child,
        ),
      );
}
