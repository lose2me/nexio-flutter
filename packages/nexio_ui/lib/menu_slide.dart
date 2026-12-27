// Sliding selection and panel pressure from NexioUI's DropdownPanelDragSelect.
part of 'nexio_ui.dart';

/// A separate coordinate space for each layer keeps the mask attached to its
/// rows while the other layer is opening or closing.
class _MenuSlide {
  _MenuSlide(this.menu, this.second);
  final _MorphMenuState menu;
  final bool second;
  final key = GlobalKey();
  late final top = menu._driver();
  late final bottom = menu._driver();
  late final alpha = menu._driver();
  late final repaint = Listenable.merge([top, bottom, alpha]);

  void highlight(RenderBox? row) {
    if (row != null) {
      final panel = key.currentContext!.findRenderObject();
      final y = row.localToGlobal(Offset.zero, ancestor: panel).dy;
      if (alpha.value <= .01) {
        top.value = y;
        bottom.value = y + row.size.height;
      } else {
        menu._spring(top, y, .85, 700);
        menu._spring(bottom, y + row.size.height, .85, 700);
      }
    }
    alpha.animateTo(
      row == null ? 0 : 1,
      duration: menu.reduce
          ? Duration.zero
          : Duration(milliseconds: row == null ? 220 : 90),
      curve: Curves.fastOutSlowIn,
    );
  }

  late final press = menu._driver();
  late final x = menu._driver();
  late final y = menu._driver();
  late final motion = Listenable.merge([press, x, y]);
  Offset? origin;
  bool get dragging => origin != null;
  Size bounds = Size.zero;

  void drag(Offset point) {
    if (menu.reduce) return;
    if (origin == null) {
      origin = point;
      final content = key.currentContext!.size!;
      bounds = Size(content.width + 16, content.height + 16);
      if (!second) menu._spring(press, 1, 1, 1755);
    }
    final offset = point - origin!;
    x.value = offset.dx;
    y.value = offset.dy;
  }

  void release() {
    if (!dragging) return;
    origin = null;
    if (!second) menu._spring(press, 0, 1, 246);
    menu._spring(x, 0, .5, 300);
    menu._spring(y, 0, .5, 300);
  }

  // Keep the lens and its text in a single transform. A submenu stretches
  // only along the drag, as its height is already animating.
  Widget transform(Widget panel) => AnimatedBuilder(
    animation: motion,
    child: panel,
    builder: (_, child) {
      final distance = Offset(x.value, y.value).distance;
      if (distance == 0 && press.value == 0) {
        return Transform(transform: Matrix4.identity(), child: child);
      }
      final side = bounds.shortestSide;
      final scale = 1 + .04 * press.value;
      final stretch = distance == 0 ? 0.0 : .008 / (side * distance);
      final aspect = bounds.aspectRatio;
      double damp(double offset) {
        final e = math.exp(-.056 * offset / side);
        return side * (1 - e) / (1 + e);
      }

      return Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..translateByDouble(damp(x.value), damp(y.value), 0, 1)
          ..scaleByDouble(
            scale + stretch * x.value * x.value * math.min(.97, aspect),
            scale +
                stretch * y.value * y.value * math.min(.97, 1 / aspect) / .6,
            1,
            1,
          ),
        child: child,
      );
    },
  );
}

class _MenuMarkPainter extends CustomPainter {
  _MenuMarkPainter(this.mark, this.brightness) : super(repaint: mark.repaint);
  final _MenuSlide mark;
  final Brightness brightness;

  @override
  void paint(Canvas canvas, Size size) {
    if (mark.alpha.value == 0) return;
    final dark = brightness == Brightness.dark;
    final rect = Rect.fromLTRB(
      0,
      mark.top.value,
      size.width,
      mark.bottom.value,
    );
    canvas.drawRSuperellipse(
      const BorderRadius.all(Radius.circular(17)).toRSuperellipse(rect),
      Paint()
        ..color = (dark ? Colors.white : Colors.black).withValues(
          alpha: (dark ? .1 : .06) * mark.alpha.value,
        ),
    );
  }

  @override
  bool shouldRepaint(_MenuMarkPainter old) =>
      old.mark != mark || old.brightness != brightness;
}
