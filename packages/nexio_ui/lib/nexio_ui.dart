// Adapted from NexioUI's grouped preferences, buttons and press feedback.
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

// Keep the same Material types on Flutter OH 3.44 and newer Flutter SDKs.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart'
    show computeHitSlop, kPrimaryButton, DragStartBehavior;
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'icons.dart';
export 'icons.dart';
export 'color_palette.dart';

part 'navigation.dart';
part 'card_expand.dart';
part 'page_indicator.dart';
part 'capsule_strip.dart';
part 'morph_menu.dart';
part 'morph_transition.dart';
part 'option_dropdown.dart';
part 'number_picker.dart';
part 'date_picker.dart';
part 'month_calendar.dart';
part 'range_grid.dart';
part 'checkbox.dart';
part 'preference_focus.dart';
part 'top_bar_material.dart';
part 'collapsible_title.dart';

const nexioBlue = Color(0xff3482ff);
const nexioMuted = Color(0xff8b9bb3);

ThemeData nexioTheme({
  Brightness brightness = Brightness.light,
  Color? accent,
  ColorScheme? colorScheme,
}) {
  final dark = (colorScheme?.brightness ?? brightness) == Brightness.dark;
  accent ??= dark ? const Color(0xff277af7) : nexioBlue;
  final background =
      colorScheme?.surfaceContainerLow ??
      (dark ? const Color(0xff000000) : const Color(0xfff4f4f4));
  final card =
      colorScheme?.surface ?? (dark ? const Color(0xff242424) : Colors.white);
  final ink =
      colorScheme?.onSurface ?? (dark ? const Color(0xfff2f2f2) : Colors.black);
  final divider =
      colorScheme?.outlineVariant.withValues(alpha: .5) ??
      ink.withValues(alpha: dark ? .10 : .06);
  final scheme =
      colorScheme ??
      ColorScheme.fromSeed(seedColor: accent, brightness: brightness).copyWith(
        surface: card,
        onSurface: ink,
        primary: accent,
        onPrimary: Colors.white,
        error: dark ? const Color(0xfff12522) : const Color(0xffe94634),
        onSurfaceVariant: dark
            ? const Color(0xff737373)
            : const Color(0xff959595),
      );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    canvasColor: background,
    cardColor: card,
    dividerColor: divider,
    dividerTheme: DividerThemeData(color: divider),
    hintColor: scheme.onSurfaceVariant,
    disabledColor: dark ? const Color(0xff666666) : const Color(0xffb2b2b2),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: ink,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w600,
        color: ink,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: background,
      showDragHandle: false,
      shape: const RoundedSuperellipseBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: card,
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(32)),
    ),
    inputDecorationTheme: const InputDecorationTheme(border: InputBorder.none),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        minimumSize: const Size(72, 48),
      ),
    ),
  );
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
    this.detailFlex = 2,
  }) : assert(detailFlex > 0);
  final String title;
  final String? subtitle, detail;
  final Color? detailColor, titleColor;
  final Widget? leading, trailing;
  final VoidCallback? onTap, onLongPress;
  final bool? chevron;
  final bool enabled, destructive;
  final double height;

  /// Maximum share for the detail, relative to three shares for the title.
  final int detailFlex;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = enabled ? theme.hintColor : theme.disabledColor;
    final summary = enabled
        ? theme.colorScheme.onSurface.withValues(
            alpha: theme.brightness == Brightness.dark ? .5 : .6,
          )
        : muted;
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
            fontWeight: FontWeight.w500,
          ),
        ),
        if (subtitle != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              subtitle!,
              style: TextStyle(color: summary, fontSize: 14, height: 1.3),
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
                    maxWidth: box.maxWidth * detailFlex / (3 + detailFlex),
                  ),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 6),
                    child: Text(
                      detail!,
                      style: TextStyle(
                        color: enabled ? detailColor ?? muted : muted,
                        fontSize: 15,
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
                  if (leading != null) ...[leading!, const SizedBox(width: 16)],
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: content,
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 6),
                    trailing!,
                  ],
                  if (chevron ?? (onTap != null && trailing == null)) ...[
                    const SizedBox(width: 7),
                    Align(
                      widthFactor: .625,
                      heightFactor: 1,
                      child: NexioIcon(
                        Directionality.of(context) == TextDirection.rtl
                            ? NexioSymbol.chevronBackward
                            : NexioSymbol.chevronForward,
                        color: muted,
                        size: 16,
                      ),
                    ),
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
    this.color,
    this.icon,
  });
  final String text;
  final VoidCallback? onPressed;
  final bool primary;

  /// A compact continuous corner and flat fill, suitable for paired dialog actions.
  final bool flat;
  final Color? color;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg =
        color ??
        (primary
            ? theme.colorScheme.primary
            : theme.colorScheme.onSurface.withValues(alpha: flat ? .06 : .07));
    final fg = !primary
        ? theme.colorScheme.onSurface
        : color == null
        ? theme.colorScheme.onPrimary
        : bg.computeLuminance() > .18
        ? Colors.black
        : Colors.white;
    return Semantics(
      enabled: onPressed != null,
      child: NexioPress(
        onTap: onPressed,
        child: Container(
          constraints: const BoxConstraints(minHeight: 50),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
          decoration: flat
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
                ),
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
                      fontWeight: flat ? FontWeight.w500 : FontWeight.w600,
                      color: fg.withValues(alpha: onPressed == null ? .38 : 1),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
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
  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    focusNode: focusNode,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    textInputAction: TextInputAction.search,
    decoration: InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Theme.of(context).hintColor),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      isDense: true,
      prefixIcon: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: 12, end: 8),
          child: NexioIcon(
            NexioSymbol.search,
            size: 24,
            color: Theme.of(context).hintColor,
          ),
        ),
      ),
      prefixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 44),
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
          fillColor ??
          Theme.of(context).colorScheme.onSurface.withValues(alpha: .055),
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
