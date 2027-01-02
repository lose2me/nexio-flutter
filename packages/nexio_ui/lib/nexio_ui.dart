// Adapted from NexioUI's grouped preferences, buttons and press feedback.
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:typed_data' show Float32List;

// Keep the same Material types on Flutter OH 3.44 and newer Flutter SDKs.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart'
    show computeHitSlop, kPrimaryButton, DragStartBehavior;
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'icons.dart';
export 'icons.dart';
export 'color_palette.dart';
export 'tablet_motion.dart';

part 'navigation.dart';
part 'card_expand.dart';
part 'sheet_handle.dart';
part 'page_indicator.dart';
part 'progress_bar.dart';
part 'flow_background.dart';
part 'flip_transition.dart';
part 'capsule_strip.dart';
part 'morph_menu.dart';
part 'menu_slide.dart';
part 'button_surface.dart';
part 'shortcut_bar.dart';
part 'morph_transition.dart';
part 'morph_backdrop.dart';
part 'page_slide.dart';
part 'option_dropdown.dart';
part 'number_picker.dart';
part 'date_picker.dart';
part 'month_calendar.dart';
part 'range_grid.dart';
part 'checkbox.dart';
part 'preference_focus.dart';
part 'top_bar_material.dart';
part 'collapsible_title.dart';
part 'theme.dart';
part 'text_field.dart';
part 'inline_number.dart';

Future<ui.FragmentProgram> _nexioProgram(String name) async {
  final asset = 'shaders/$name';
  try {
    return await ui.FragmentProgram.fromAsset('packages/nexio_ui/$asset');
  } on Exception {
    // In the package's own tests assets belong to the root.
    return ui.FragmentProgram.fromAsset(asset);
  }
}

class NexioPress extends StatefulWidget {
  const NexioPress({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.label,
    this.scale = .97,
  });
  final String? label;
  final Widget child;
  final VoidCallback? onTap, onLongPress;
  final double scale;
  @override
  State<NexioPress> createState() => _PressState();
}

class _PressState extends State<NexioPress>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  AnimationController get response =>
      _controller ??= AnimationController.unbounded(vsync: this, value: 1);
  PointerDownEvent? down;
  late double slop;
  bool focused = false;

  // Visual feedback starts on contact. Only GestureDetector can commit an
  // action, so scrolling or losing the gesture arena cannot activate a row.
  void begin(PointerDownEvent event) {
    if (down != null || event.buttons & kPrimaryButton == 0) return;
    down = event;
    slop = computeHitSlop(event.kind, MediaQuery.gestureSettingsOf(context));
    // Seed a visible first frame, even for a tap shorter than one vsync.
    response.value += (widget.scale - response.value) * .25;
    animate();
  }

  void move(PointerMoveEvent event) {
    final start = down;
    if (start == null || start.pointer != event.pointer) return;
    if ((event.position - start.position).distanceSquared > slop * slop) {
      down = null;
      animate(cancel: true);
    }
  }

  void end(PointerEvent event) {
    if (event.pointer != down?.pointer) return;
    down = null;
    animate(cancel: event is PointerCancelEvent);
  }

  void animate({bool cancel = false}) {
    final pressed = down != null || focused;
    response.animateTo(
      pressed ? widget.scale : 1,
      duration: Duration(milliseconds: pressed || cancel ? 94 : 290),
      curve: pressed || cancel ? Curves.easeOutCubic : Curves.easeOutBack,
    );
  }

  @override
  void dispose() {
    // A drag can replace the card while its original pointer is still down.
    down = null;
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null && widget.onLongPress == null) return widget.child;
    final motion =
        !MediaQuery.disableAnimationsOf(context) && widget.scale != 1;
    return Semantics(
      button: true,
      label: widget.label,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: (value) {
          focused = value;
          if (motion) animate();
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap?.call();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onLongPress: widget.onLongPress,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: motion ? begin : null,
            onPointerMove: move,
            onPointerUp: end,
            onPointerCancel: end,
            child: ScaleTransition(
              scale: motion ? response : const AlwaysStoppedAnimation(1),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

class NexioCard extends StatelessWidget {
  const NexioCard({
    super.key,
    required this.children,
    this.color,
    this.radius = 22,
    this.padding = EdgeInsets.zero,
  });
  final List<Widget> children;
  final Color? color;
  final double radius;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => Material(
    color: color ?? Theme.of(context).cardColor,
    shape: RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(radius),
    ),
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    ),
  );
}

class NexioTile extends StatelessWidget {
  const NexioTile(
    this.title, {
    super.key,
    this.subtitle,
    this.detail,
    this.detailColor,
    this.titleColor,
    this.leading,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.chevron,
    this.enabled = true,
    this.destructive = false,
    this.height = 56,
    this.leadingGap = 16,
    this.verticalPadding = 16,
    this.detailFlex,
  }) : assert(detailFlex == null || detailFlex > 0);
  final String title;
  final String? subtitle, detail;
  final Color? detailColor, titleColor;
  final Widget? leading, trailing;
  final VoidCallback? onTap, onLongPress;
  final bool? chevron;
  final bool enabled, destructive;
  final double height, leadingGap, verticalPadding;

  /// Override the default 60% value-and-arrow limit for custom controls.
  /// The override assigns [detailFlex] shares to the value and 3 to the title.
  final int? detailFlex;

  double get _arrowWidth => leading == null ? 10 : 17;

  double _detailWidth(double available, bool arrow) {
    final flex = detailFlex;
    if (flex != null) return available * flex / (3 + flex);
    // The outer Row has already laid out the arrow. Include it in the
    // trailing limit, leaving the 8 dp label gap outside that limit.
    final icon = arrow ? 8 + _arrowWidth : 0.0;
    final end = (available + icon - 8) * .6;
    return math.max(0, 8 + end - icon);
  }

  Widget _arrow(BuildContext context, Color color) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    if (leading != null) {
      return NexioIcon(
        rtl ? NexioSymbol.chevronBackward : NexioSymbol.chevronForward,
        color: color,
        size: _arrowWidth,
      );
    }
    final icon = NexioIcon(NexioSymbol.preferenceArrow, color: color, size: 16);
    return Align(
      widthFactor: _arrowWidth / 16,
      heightFactor: 1,
      child: rtl ? Transform.flip(flipX: true, child: icon) : icon,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = NexioContentColors.of(context);
    final muted = enabled ? colors.actions : theme.disabledColor;
    final summary = enabled ? colors.summary : muted;
    final arrow = chevron ?? (onTap != null && trailing == null);
    final labels = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: TextStyle(
            color: !enabled
                ? muted
                : titleColor ??
                      (destructive
                          ? const Color(0xffff3838)
                          : theme.colorScheme.onSurface),
            fontSize: 17,
            height: 1.32,
            letterSpacing: 0,
            fontWeight: FontWeight.w500,
          ),
        ),
        if (subtitle != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              subtitle!,
              style: TextStyle(
                color: summary,
                fontSize: 14,
                height: 1.3,
                letterSpacing: 0,
              ),
            ),
          ),
      ],
    );
    // Let a short value shrink to its natural width before wrapping the
    // subtitle. Bound long values so the title retains a readable column.
    final content = detail == null
        ? labels
        : LayoutBuilder(
            builder: (context, box) => Row(
              children: [
                Expanded(child: labels),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: _detailWidth(box.maxWidth, arrow),
                  ),
                  child: Padding(
                    padding: EdgeInsetsDirectional.only(
                      start: detailFlex == null ? 8 : 6,
                    ),
                    child: Text(
                      detail!,
                      style: TextStyle(
                        color: enabled ? detailColor ?? muted : muted,
                        fontSize: 14.5,
                        letterSpacing: 0,
                      ),
                      textAlign: TextAlign.end,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          );
    return NexioPreferenceFocus.mark(
      context,
      title,
      Semantics(
        enabled: enabled,
        child: IgnorePointer(
          ignoring: !enabled,
          child: NexioPress(
            onTap: onTap,
            onLongPress: onLongPress,
            scale: .984,
            child: Container(
              constraints: BoxConstraints(
                minHeight: subtitle == null ? height : height + 20,
              ),
              padding: EdgeInsetsDirectional.only(
                start: 16,
                end: leading == null ? 16 : 13,
              ),
              child: Row(
                children: [
                  if (leading != null) ...[
                    leading!,
                    SizedBox(width: leadingGap),
                  ],
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: verticalPadding),
                      child: content,
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 6),
                    trailing!,
                  ],
                  if (arrow) ...[
                    const SizedBox(width: 8),
                    _arrow(context, muted),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class NexioButton extends StatelessWidget {
  const NexioButton(
    this.text, {
    super.key,
    required this.onPressed,
    this.primary = true,
    this.flat = false,
    this.fontWeight,
    this.color,
    this.foregroundColor,
    this.icon,
    this.surfaceBuilder,
  });
  final String text;
  final VoidCallback? onPressed;
  final bool primary;

  /// A compact continuous corner and flat fill, suitable for paired dialog actions.
  final bool flat;

  /// Defaults to medium on flat actions and semibold on filled actions.
  final FontWeight? fontWeight;
  final Color? color, foregroundColor;
  final IconData? icon;

  /// Adds a floating surface that moves together with its contents. The
  /// tap target stays fixed while the surface follows the finger.
  final NexioButtonSurface? surfaceBuilder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg =
        color ??
        (primary
            ? theme.colorScheme.primary
            : theme.colorScheme.onSurface.withValues(alpha: flat ? .06 : .07));
    final fg =
        foregroundColor ??
        (!primary
            ? theme.colorScheme.onSurface
            : color == null
            ? theme.colorScheme.onPrimary
            : bg.computeLuminance() > .18
            ? Colors.black
            : Colors.white);
    final surface = surfaceBuilder;
    final disabledAlpha = surface == null ? .38 : .4;
    final label = Container(
      constraints: BoxConstraints(minHeight: surface == null ? 50 : 48),
      padding: surface == null
          ? const EdgeInsets.symmetric(horizontal: 15, vertical: 9)
          : const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Align(
        heightFactor: 1,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, color: fg, size: 20),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight:
                      fontWeight ?? (flat ? FontWeight.w500 : FontWeight.w600),
                  color: fg.withValues(
                    alpha: onPressed == null ? disabledAlpha : 1,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return Semantics(
      enabled: onPressed != null,
      child: NexioPress(
        onTap: onPressed,
        scale: surface == null ? .97 : 1,
        child: surface == null
            ? DecoratedBox(decoration: _decoration(bg), child: label)
            : onPressed == null
            ? surface(context, bg, null, label)
            : _ButtonSurface(surface, bg, label),
      ),
    );
  }

  Decoration _decoration(Color bg) => flat
      ? ShapeDecoration(
          color: bg.withValues(
            alpha: primary ? (onPressed == null ? .38 : .84) : bg.a,
          ),
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        )
      : BoxDecoration(
          color: bg.withValues(alpha: primary ? .77 : bg.a),
          borderRadius: BorderRadius.circular(40),
          boxShadow: primary
              ? [
                  BoxShadow(
                    color: bg.withValues(alpha: .25),
                    offset: const Offset(0, 4),
                    blurRadius: 15,
                  ),
                ]
              : null,
        );
}

class NexioSearch extends StatelessWidget {
  const NexioSearch({
    super.key,
    required this.hint,
    this.controller,
    this.onChanged,
    this.focusNode,
    this.onSubmitted,
    this.fillColor,
    this.clearLabel,
    this.onClear,
  });
  final String hint;
  final String? clearLabel;
  final VoidCallback? onClear;
  final Color? fillColor;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged, onSubmitted;
  static const _style = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w500,
    height: 1.3,
  );
  static const _minHeight = 45.0;
  static const _padding = EdgeInsets.symmetric(horizontal: 16, vertical: 11);

  /// Resting diameter for an action alongside the search field.
  static double heightOf(BuildContext context) {
    final size = MediaQuery.textScalerOf(context).scale(_style.fontSize!);
    return math.max(_minHeight, size * _style.height! + _padding.vertical);
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    focusNode: focusNode,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    textInputAction: TextInputAction.search,
    style: _style,
    decoration: InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: Theme.of(context).hintColor,
        fontSize: 16,
        fontWeight: FontWeight.w500,
      ),
      contentPadding: _padding,
      isDense: true,
      prefixIcon: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Padding(
          // Material 3 inserts another 4 dp between the icon and the field.
          padding: const EdgeInsetsDirectional.only(start: 12, end: 4),
          child: NexioIcon(
            NexioSymbol.searchField,
            size: 24,
            color: Theme.of(context).hintColor,
          ),
        ),
      ),
      prefixIconConstraints: const BoxConstraints(
        minWidth: 40,
        minHeight: _minHeight,
      ),
      suffixIcon: onClear == null
          ? null
          : IconButton(
              tooltip: clearLabel,
              icon: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: .06),
                ),
                child: SizedBox.square(
                  dimension: 18,
                  child: Center(
                    child: Icon(
                      Icons.close_rounded,
                      size: 11,
                      color: Theme.of(context).hintColor,
                    ),
                  ),
                ),
              ),
              onPressed: onClear,
            ),
      suffixIconConstraints: const BoxConstraints(maxHeight: 44, maxWidth: 48),
      filled: true,
      fillColor:
          fillColor ?? Theme.of(context).colorScheme.surfaceContainerHigh,
      border: OutlineInputBorder(
        borderSide: BorderSide.none,
        borderRadius: BorderRadius.circular(40),
      ),
    ),
  );
}

class NexioSection extends StatelessWidget {
  const NexioSection(this.title, {super.key, this.top = 22});
  final String title;
  final double top;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(12, top, 12, 7),
    child: Text(
      title,
      style: const TextStyle(
        color: nexioMuted,
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
    ),
  );
}
