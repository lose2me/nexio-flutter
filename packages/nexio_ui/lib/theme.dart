part of 'nexio_ui.dart';

const nexioBlue = Color(0xff3482ff);
const nexioMuted = Color(0xff8b9bb3);

/// Summary and trailing text are composited over the actual card or glass.
@immutable
class NexioContentColors extends ThemeExtension<NexioContentColors> {
  const NexioContentColors({required this.summary, required this.actions});

  final Color summary, actions;

  static NexioContentColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<NexioContentColors>() ??
        NexioContentColors.fromScheme(theme.colorScheme);
  }

  NexioContentColors.fromScheme(ColorScheme scheme)
    : summary = scheme.onSurfaceVariant,
      actions = scheme.onSurfaceVariant;

  static const light = NexioContentColors(
    summary: Color(0x99000000),
    actions: Color(0x66000000),
  );
  static const dark = NexioContentColors(
    summary: Color(0x80ffffff),
    actions: Color(0x66ffffff),
  );

  @override
  NexioContentColors copyWith({Color? summary, Color? actions}) =>
      NexioContentColors(
        summary: summary ?? this.summary,
        actions: actions ?? this.actions,
      );

  @override
  NexioContentColors lerp(NexioContentColors? other, double t) {
    if (other == null) return this;
    return NexioContentColors(
      summary: Color.lerp(summary, other.summary, t)!,
      actions: Color.lerp(actions, other.actions, t)!,
    );
  }
}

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
        surfaceContainerHigh: dark
            ? const Color(0xff242424)
            : const Color(0xffe8e8e8),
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
    extensions: [
      if (colorScheme != null)
        NexioContentColors.fromScheme(colorScheme)
      else
        dark ? NexioContentColors.dark : NexioContentColors.light,
    ],
    scaffoldBackgroundColor: background,
    canvasColor: background,
    cardColor: card,
    dividerColor: divider,
    dividerTheme: DividerThemeData(color: divider),
    hintColor:
        colorScheme?.onSurfaceVariant ??
        (dark ? const Color(0xff666666) : const Color(0xffa2a2a2)),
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
