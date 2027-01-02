// Flutter adaptation of NexioUI's MorphDropdownMenu and DropdownSubmenuPanel.
part of 'nexio_ui.dart';

/// A row with an optional leading icon and selection indicator.
class NexioMenuItem {
  const NexioMenuItem(
    this.title,
    this.onTap, {
    this.icon,
    this.selected,
    this.summary,
  });
  final String title;
  final String? summary;
  final Widget? icon;
  final bool? selected;
  final VoidCallback onTap;
}

/// A heading which opens a second menu, anchored to the first row.
class NexioMenuGroup {
  const NexioMenuGroup(this.title, this.detail, this.choices, {this.icon});
  final String title, detail;
  final Widget? icon;
  final List<NexioMenuItem> choices;
}

/// The panel keeps its final text layout while its visible bounds change.
abstract interface class NexioMenuPanel implements Widget {
  /// Zero at the trigger, one at the full panel size.
  double get progress;
}

typedef NexioMenuSurfaceBuilder =
    Widget Function(BuildContext context, double radius, NexioMenuPanel panel);

/// A panel expands out of [child]. Supply a [surfaceBuilder] to draw a glass
/// or custom surface. Its child must be clipped to the specified radius.
class NexioMorphMenu extends StatefulWidget {
  const NexioMorphMenu({
    super.key,
    required this.label,
    required this.child,
    required this.items,
    this.description,
    this.group,
    this.controller,
    this.surfaceBuilder,
    this.isolateSubmenuBackdrop = false,
    this.haptics = true,
    this.width = 200,
    this.maxHeight,
    this.keepTriggerVisible = false,
    this.anchorPadding = EdgeInsets.zero,
  }) : assert(width >= 140),
       assert(maxHeight == null || maxHeight > 0);

  final String label;
  final Widget child;
  final List<NexioMenuItem> items;

  /// Optional explanatory text. Leave [items] empty for an information popover.
  final String? description;
  final NexioMenuGroup? group;
  final MenuController? controller;
  final NexioMenuSurfaceBuilder? surfaceBuilder;

  /// For live glass, sample the page and the underlying menu text once.
  /// The primary surface builder must also support an empty, tight child.
  final bool isolateSubmenuBackdrop;
  final bool haptics;
  final double width;

  /// Upper bound for the scrollable panel, within safe areas and the keyboard.
  final double? maxHeight;

  /// Keep a surrounding label visible for a preference row.
  final bool keepTriggerVisible;

  /// Restrict the origin of the transition without reducing the hit target.
  final EdgeInsetsGeometry anchorPadding;

  @override
  State<NexioMorphMenu> createState() => _MorphMenuState();
}

class _MorphMenuState extends State<NexioMorphMenu>
    with TickerProviderStateMixin {
  final local = MenuController();
  MenuController get menu => widget.controller ?? local;
  // Preference lists can discard an unopened menu. Never create a ticker
  // during dispose, when the state's inherited TickerMode is unavailable.
  final _drivers = <AnimationController>[];
  AnimationController _driver() {
    final controller = AnimationController.unbounded(vsync: this);
    _drivers.add(controller);
    return controller;
  }

  late final size = _driver();
  late final origin = _driver();
  late final layer = _driver();
  final rows = <(bool, int), GlobalKey>{};
  final panels = <bool, _MenuSlide>{};
  bool closing = false, expanded = false;
  late double foldedHeight;
  bool get reduce => MediaQuery.disableAnimationsOf(context);
  (bool, int)? hover;
  Timer? hoverTimer;
  double hoverY = 0;
  bool waitingForRow = false;

  @override
  void dispose() {
    hoverTimer?.cancel();
    for (final driver in _drivers) {
      driver.dispose();
    }
    super.dispose();
  }

  void _spring(
    AnimationController animation,
    double target,
    double damping,
    double stiffness, {
    VoidCallback? done,
  }) {
    if (reduce || animation.value == target) {
      animation.value = target;
      done?.call();
      return;
    }
    animation
        .animateWith(
          SpringSimulation(
            SpringDescription.withDampingRatio(
              mass: 1,
              stiffness: stiffness,
              ratio: damping,
            ),
            animation.value,
            target,
            animation.velocity,
            snapToEnd: true,
            tolerance: const Tolerance(distance: .0001, velocity: .002),
          ),
        )
        .then((_) => done?.call());
  }

  void _show(Offset? position, VoidCallback show) {
    if (menu.isOpen && !closing) return;
    closing = false;
    if (widget.haptics) HapticFeedback.selectionClick();
    show();
    _spring(origin, 1, .77, 420);
    _spring(size, 1, .77, 220);
  }

  void _hide(VoidCallback hide) {
    if (closing) return;
    _cancelSlide();
    closing = true;
    expanded = false;
    _spring(layer, 0, .95, 900);
    _spring(origin, 0, .9, 620);
    _spring(
      size,
      0,
      .9,
      620,
      done: () {
        if (mounted && closing) hide();
      },
    );
  }

  void _toggleLayer() {
    if (closing) return;
    hoverTimer?.cancel();
    if (widget.haptics) HapticFeedback.selectionClick();
    _mark(null);
    panels[expanded]?.release();
    if (!expanded) {
      // Match the source row at the current font scale, plus the two insets.
      foldedHeight = rows[(false, -1)]!.currentContext!.size!.height + 16;
    }
    setState(() => expanded = !expanded);
    _spring(layer, expanded ? 1 : 0, expanded ? .72 : .9, expanded ? 380 : 620);
  }

  void _back() {
    if (expanded) {
      _toggleLayer();
    } else {
      menu.close();
    }
  }

  void _activate(bool second, int index) {
    // A held header can change layers before its original tap ends.
    if (closing || second != expanded) return;
    if (index < 0) return _toggleLayer();
    final items = expanded ? widget.group?.choices : widget.items;
    if (items == null || index >= items.length) return;
    menu.close();
    items[index].onTap();
  }

  void _mark((bool, int)? next) {
    if (hover == next) return;
    hover = next;
    final panel = panels[expanded]!;
    final row = next == null
        ? null
        : rows[next]!.currentContext!.findRenderObject()! as RenderBox;
    panel.highlight(row);
    if (row != null && widget.haptics) HapticFeedback.selectionClick();
  }

  void _drag(Offset point, {bool inPanel = false}) {
    if (closing || !menu.isOpen || size.value < .98) return;
    (bool, int)? hit;
    for (final row in rows.entries) {
      if (row.key.$1 != expanded) continue;
      final box = row.value.currentContext?.findRenderObject();
      if (box is RenderBox &&
          box.hasSize &&
          (Offset.zero & box.size).contains(box.globalToLocal(point))) {
        final scroll = Scrollable.of(row.value.currentContext!).position;
        // A panel that overflows uses its normal scroll gesture. A long
        // press from the trigger can still reach rows inside its viewport.
        if (inPanel && scroll.maxScrollExtent > scroll.minScrollExtent) return;
        final RenderObject? viewport = RenderAbstractViewport.maybeOf(box);
        if (viewport is RenderBox &&
            !(Offset.zero & viewport.size).contains(
              viewport.globalToLocal(point),
            )) {
          break;
        }
        hit = row.key;
        break;
      }
    }
    final panel = panels[expanded]!;
    if (hit != null || panel.dragging) panel.drag(point);
    if (waitingForRow && hit?.$2 == -1) return;
    if (hit != null) waitingForRow = false;
    final changed = hover != hit;
    if (!changed && (hit?.$2 != -1 || (point.dy - hoverY).abs() < 8)) return;
    hoverTimer?.cancel();
    if (hit?.$2 == -1) {
      hoverY = point.dy;
      hoverTimer = Timer(const Duration(milliseconds: 500), () {
        // Do not immediately fold a submenu under the same finger.
        waitingForRow = true;
        _toggleLayer();
      });
    }
    _mark(hit);
  }

  void _cancelSlide() {
    hoverTimer?.cancel();
    waitingForRow = false;
    panels[expanded]?.release();
    _mark(null);
  }

  void _finish() {
    final index = hover;
    _cancelSlide();
    if (index != null) _activate(index.$1, index.$2);
  }

  @override
  Widget build(BuildContext context) {
    return RawMenuAnchor(
      controller: menu,
      consumeOutsideTaps: true,
      onOpenRequested: _show,
      onCloseRequested: _hide,
      overlayBuilder: _overlay,
      builder: (context, controller, child) => PopScope(
        canPop: !controller.isOpen,
        onPopInvokedWithResult: (popped, _) {
          if (!popped && controller.isOpen) _back();
        },
        child: GestureDetector(
          onLongPressStart: (_) => controller.open(),
          onLongPressMoveUpdate: (details) => _drag(details.globalPosition),
          onLongPressCancel: _cancelSlide,
          onLongPressEnd: (_) => _finish(),
          child: NexioPress(
            label: widget.label,
            onTap: controller.open,
            child: widget.keepTriggerVisible
                ? child!
                : AnimatedBuilder(
                    animation: size,
                    child: child,
                    builder: (_, trigger) => Opacity(
                      opacity: (1 - size.value * 2).clamp(0.0, 1.0),
                      child: trigger,
                    ),
                  ),
          ),
        ),
      ),
      child: widget.child,
    );
  }

  Widget _row(
    BuildContext context,
    bool second,
    int index,
    String title,
    Widget? icon, {
    bool? selected,
    String? detail,
  }) {
    final theme = Theme.of(context);
    final key = (second, index);
    // The app bar marks a selection with the tick alone. A preference
    // dropdown also accents the selected value.
    final menuInk = theme.brightness == Brightness.dark
        ? const Color(0xffe8e4de)
        : const Color(0xff1a1a1a);
    final titleColor = !widget.keepTriggerVisible
        ? menuInk
        : selected == true
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurface;
    final detailColor = menuInk.withValues(alpha: .55);
    return Semantics(
      selected: selected,
      child: NexioPress(
        key: rows.putIfAbsent(key, GlobalKey.new),
        scale: 1,
        onTap: () => _activate(second, index),
        child: Container(
          constraints: BoxConstraints(
            minHeight: detail != null
                ? 66
                : widget.keepTriggerVisible
                ? 41.5
                : 44,
          ),
          padding: EdgeInsets.symmetric(
            horizontal: 14,
            vertical: widget.keepTriggerVisible ? 10.5 : 7,
          ),
          child: Row(
            children: [
              if (icon != null) ...[icon, const SizedBox(width: 10)],
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15.6,
                        height: widget.keepTriggerVisible ? 1.3 : 23 / 15.6,
                        letterSpacing: 0,
                        color: titleColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (detail != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          detail,
                          style: TextStyle(
                            fontSize: 14,
                            height: widget.keepTriggerVisible ? 1.35 : 20 / 14,
                            letterSpacing: 0,
                            color: detailColor,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (index == -1)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 8),
                  child: Align(
                    widthFactor: 10 / 16,
                    heightFactor: 1,
                    child: RotationTransition(
                      turns: Tween(begin: 0.0, end: .25).animate(layer),
                      child: NexioIcon(
                        NexioSymbol.chevronForward,
                        size: 16,
                        color: detailColor,
                      ),
                    ),
                  ),
                )
              else if (selected == true)
                NexioIcon(
                  NexioSymbol.check,
                  color: theme.colorScheme.primary,
                  size: 20,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _entries(BuildContext context, bool second) {
    final group = widget.group;
    final items = second ? group!.choices : widget.items;
    final mark = panels.putIfAbsent(second, () => _MenuSlide(this, second));
    return SingleChildScrollView(
      primary: false,
      padding: const EdgeInsets.all(8),
      child: CustomPaint(
        key: mark.key,
        foregroundPainter: _MenuMarkPainter(mark, Theme.of(context).brightness),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!second && widget.description != null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  widget.description!,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.42,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: .62),
                  ),
                ),
              ),
            if (group != null)
              AnimatedBuilder(
                animation: layer,
                builder: (_, row) => Opacity(
                  opacity: !second && layer.value > 0 ? 0 : 1,
                  child: row,
                ),
                child: _row(
                  context,
                  second,
                  -1,
                  group.title,
                  group.icon,
                  detail: group.detail,
                ),
              ),
            if (second)
              Divider(
                height: 16,
                thickness: .6,
                indent: 12,
                endIndent: 12,
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: .08),
              ),
            for (var i = 0; i < items.length; i++)
              _row(
                context,
                second,
                i,
                items[i].title,
                items[i].icon,
                selected: items[i].selected,
                detail: items[i].summary,
              ),
          ],
        ),
      ),
    );
  }

  Widget _surface(BuildContext context, double radius, NexioMenuPanel child) =>
      widget.surfaceBuilder?.call(context, radius, child) ??
      Material(
        elevation: 8,
        color: Theme.of(context).cardColor,
        shadowColor: Colors.black26,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
        clipBehavior: Clip.antiAlias,
        child: child,
      );

  // A nested glass surface samples the page and primary labels. Remove the
  // covered primary tint, and let the returning label outlive its own tint.
  Widget _layeredSurface(
    BuildContext context,
    double radius,
    _MenuReveal content, {
    required bool second,
    required double materialAlpha,
  }) {
    final surface = _surface(context, radius, _MenuFill(content.progress));
    final cut = !second && materialAlpha == 1;
    return Stack(
      key: panels[second]!.surface,
      children: [
        Positioned.fill(
          child: second
              ? Opacity(opacity: materialAlpha, child: surface)
              : ClipPath(
                  clipper: cut
                      ? _UnderMenuClip(panels[false]!, panels[true]!)
                      : null,
                  clipBehavior: cut ? Clip.hardEdge : Clip.none,
                  child: surface,
                ),
        ),
        ClipRSuperellipse(
          borderRadius: BorderRadius.circular(radius),
          child: content,
        ),
      ],
    );
  }

  Widget _overlay(BuildContext context, RawMenuOverlayInfo info) {
    final screen = info.overlaySize;
    final media = MediaQuery.of(context);
    final direction = Directionality.of(context);
    final rtl = direction == TextDirection.rtl;
    final padded = widget.anchorPadding
        .resolve(direction)
        .deflateRect(info.anchorRect);
    final anchor = padded.isEmpty ? info.anchorRect : padded;
    final full = Offset.zero & screen;
    final panels = DisplayFeatureSubScreen.subScreensInBounds(
      full,
      DisplayFeatureSubScreen.avoidBounds(media),
    );
    // Constrain to the trigger's pane, even for a narrow split or tabletop fold.
    final panel = panels.firstWhere(
      (r) => r.contains(anchor.center),
      orElse: () => full,
    );
    final inset = media.viewPadding;
    final keyboard = media.viewInsets;
    final safe = panel.intersect(
      Rect.fromLTRB(
        math.max(inset.left, keyboard.left),
        math.max(inset.top, keyboard.top),
        screen.width - math.max(inset.right, keyboard.right),
        screen.height - math.max(inset.bottom, keyboard.bottom),
      ),
    );
    final available = safe.deflate(8);
    final bounds = available.isEmpty ? panel : available;
    // A toolbar can place a perfectly safe 42dp button 6dp from the
    // screen edge. Only apply the 8dp gutter on the far side of the menu.
    final triggerBounds = safe.isEmpty ? panel : safe;
    final maxWidth = bounds.width;
    final textSize = media.textScaler.scale(15.6);
    final width = math.min(
      maxWidth,
      widget.width + math.max(0.0, textSize - 15.6) * 6,
    );
    final left = (rtl ? anchor.left : anchor.right - width).clamp(
      bounds.left,
      math.max(bounds.left, bounds.right - width),
    );
    final top = anchor.top.clamp(triggerBounds.top, triggerBounds.bottom);
    final bottom = anchor.bottom.clamp(triggerBounds.top, triggerBounds.bottom);
    final above = bottom - bounds.top;
    final below = bounds.bottom - top;
    // Allow short menus to open down at the bottom of a preference panel.
    // Reserve space for either layer to avoid flipping on submenu selection.
    final group = widget.group;
    final rows = math.max(widget.items.length, group?.choices.length ?? 0);
    final rowHeight = widget.keepTriggerVisible
        ? math.max(41.5, textSize * 1.3 + 21)
        : math.max(44.0, textSize * (23 / 15.6) + 14);
    // NexioUI's preference popup measures at most the first eight rows.
    // Include the top inset, with the bottom inset on the last row only.
    final limit = math.min(
      widget.maxHeight ?? double.infinity,
      widget.keepTriggerVisible && rows > 8
          ? 8 + 8 * rowHeight
          : double.infinity,
    );
    int summaries(List<NexioMenuItem> items) =>
        items.where((item) => item.summary != null).length;
    final lines = math.max(
      summaries(widget.items),
      group == null ? 0 : summaries(group.choices),
    );
    final contentHeight = math.min(
      limit,
      16 +
          rows * rowHeight +
          lines * (media.textScaler.scale(14) * 1.35 + 2) +
          (group == null ? 0 : 80) +
          (widget.description == null ? 0 : 8 * textSize),
    );
    final upward = below < contentHeight && above > below;
    final height = math.min(limit, math.max(0.0, upward ? above : below));
    final align = Alignment(rtl ? -1 : 1, upward ? 1 : -1);
    final main = SizedBox(width: width, child: _entries(context, false));
    final sub = widget.group == null
        ? null
        : SizedBox(width: width, child: _entries(context, true));
    return TapRegion(
      groupId: info.tapRegionGroupId,
      child: Stack(
        children: [
          ModalBarrier(
            dismissible: true,
            onDismiss: menu.close,
            semanticsLabel: MaterialLocalizations.of(
              context,
            ).modalBarrierDismissLabel,
          ),
          Positioned(
            left: left.toDouble(),
            top: upward ? null : top,
            bottom: upward ? screen.height - bottom : null,
            width: width,
            height: height,
            child: Align(
              alignment: align,
              child: CallbackShortcuts(
                bindings: {
                  const SingleActivator(LogicalKeyboardKey.escape): _back,
                },
                // Once a pan wins the arena, Flutter sends onPanEnd even
                // on pointer cancellation. Clear the selection first.
                child: Listener(
                  onPointerCancel: (_) => _cancelSlide(),
                  child: GestureDetector(
                    excludeFromSemantics: true,
                    dragStartBehavior: DragStartBehavior.down,
                    onPanDown: (d) => _drag(d.globalPosition, inPanel: true),
                    onPanUpdate: (d) => _drag(d.globalPosition, inPanel: true),
                    onPanEnd: (_) => _finish(),
                    onPanCancel: _cancelSlide,
                    child: FocusScope(
                      autofocus: true,
                      child: AnimatedBuilder(
                        animation: Listenable.merge([size, origin, layer]),
                        builder: (context, _) {
                          return _animatePanels(
                            context,
                            width,
                            upward,
                            main,
                            sub,
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _animatePanels(
    BuildContext context,
    double width,
    bool upward,
    Widget main,
    Widget? sub,
  ) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final align = Alignment(rtl ? -1 : 1, upward ? 1 : -1);
    final alignment = upward ? Alignment.bottomCenter : Alignment.topCenter;
    final direction = upward ? -1.0 : 1.0;
    final f = size.value.clamp(0.0, 1.05);
    final t = layer.value.clamp(0.0, 1.06);
    final clamped = f.clamp(0.0, 1.0);
    final scale = (42 / width.clamp(42, double.infinity));
    final contentScale = scale + (1 - scale) * clamped;
    final shift = .5 * origin.value * (1 - contentScale);
    final opacity = ((f - .3) / .4).clamp(0.0, 1.0);
    final radius = 21 + 4 * clamped;
    final content = _MenuReveal(
      extent: clamped,
      collapsed: const Size.square(42),
      alignment: Alignment.center,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor.withValues(alpha: .32 * t),
        ),
        child: Opacity(
          opacity: opacity,
          child: Transform.scale(scale: contentScale, child: main),
        ),
      ),
    );
    final split = widget.isolateSubmenuBackdrop && sub != null;
    // The submenu material settles ahead of the height spring, and fades
    // out with the main panel when dismissing both levels in one gesture.
    final fade = ((clamped - .75) * 4).clamp(0.0, 1.0);
    final materialAlpha = (t * (expanded ? 10 : 6)).clamp(0.0, 1.0);
    final panel = split
        ? _layeredSurface(
            context,
            radius,
            content,
            second: false,
            materialAlpha: materialAlpha * fade,
          )
        : _surface(context, radius, content);
    final slide = 8 * t.clamp(0.0, 1.0);
    // Only the height of the secondary surface overshoots. Keep the width,
    // header and text anchored during the bounce.
    final nested = sub != null && t > 0
        ? _MenuReveal(
            extent: t,
            collapsed: Size(width, foldedHeight),
            alignment: alignment,
            child: sub,
          )
        : null;
    return Transform.scale(
      scale: math.max(1, f),
      alignment: align,
      child: FractionalTranslation(
        translation: Offset(rtl ? shift : -shift, direction * shift),
        child: Stack(
          alignment: align,
          children: [
            IgnorePointer(
              ignoring: expanded || closing,
              child: ExcludeFocus(
                excluding: expanded,
                child: ExcludeSemantics(
                  excluding: expanded,
                  child: Transform.scale(
                    alignment: align,
                    scale: 1 - .04 * t,
                    child: panels[false]!.transform(panel),
                  ),
                ),
              ),
            ),
            if (nested != null)
              Padding(
                padding: EdgeInsets.only(
                  top: upward ? 0 : slide,
                  bottom: upward ? slide : 0,
                ),
                child: IgnorePointer(
                  ignoring: !expanded || closing,
                  child: Transform.scale(
                    alignment: align,
                    scale: clamped,
                    child: Opacity(
                      opacity: split ? fade : fade * materialAlpha,
                      child: panels[true]!.transform(
                        split
                            ? _layeredSurface(
                                context,
                                25,
                                nested,
                                second: true,
                                materialAlpha: materialAlpha,
                              )
                            : _surface(context, 25, nested),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Measure the content at its final width. The animated surface clips it
/// without reflowing text or changing scroll extents on every frame.
class _MenuReveal extends SingleChildRenderObjectWidget
    implements NexioMenuPanel {
  const _MenuReveal({
    required this.extent,
    required this.collapsed,
    required this.alignment,
    required super.child,
  });
  final double extent;
  @override
  double get progress => extent.clamp(0.0, 1.0);
  final Size collapsed;
  final Alignment alignment;

  @override
  _RevealBox createRenderObject(BuildContext context) =>
      _RevealBox(extent, collapsed, alignment);

  @override
  void updateRenderObject(BuildContext context, _RevealBox renderObject) {
    renderObject.update(extent, collapsed, alignment);
  }
}

class _RevealBox extends RenderShiftedBox {
  _RevealBox(this.progress, this.collapsed, this.alignment) : super(null);
  double progress;
  Size collapsed;
  Alignment alignment;

  void update(double next, Size nextSize, Alignment nextAlignment) {
    if (progress == next && collapsed == nextSize && alignment == nextAlignment)
      return;
    progress = next;
    collapsed = nextSize;
    alignment = nextAlignment;
    markNeedsLayout();
  }

  Size _measure(Size actual) => Size.lerp(collapsed, actual, progress)!;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.constrain(
    _measure(child!.getDryLayout(constraints.loosen())),
  );

  @override
  void performLayout() {
    final box = child!..layout(constraints.loosen(), parentUsesSize: true);
    size = constraints.constrain(_measure(box.size));
    (box.parentData! as BoxParentData).offset = alignment.alongOffset(
      Offset(size.width - box.size.width, size.height - box.size.height),
    );
  }
}
