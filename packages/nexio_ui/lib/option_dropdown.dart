// Flutter adaptation of NexioUI's OptionDropdownMenu.
part of 'nexio_ui.dart';

/// A controlled single-choice preference. The label remains visible while
/// the selected value opens a menu. Labels are supplied already localized.
class NexioOptionDropdown<T extends Object> extends StatelessWidget {
  const NexioOptionDropdown({
    super.key,
    required this.title,
    required this.value,
    required this.options,
    required this.onChanged,
    this.subtitle,
    this.summaries,
    this.haptics = true,
    this.width = 200,
    this.maxHeight,
    this.surfaceBuilder,
  });

  final String title;
  final String? subtitle;
  final T value;
  final Map<T, String> options;

  /// Per-choice explanations, displayed only inside the open menu.
  final Map<T, String>? summaries;
  final ValueChanged<T>? onChanged;
  final bool haptics;
  final double width;
  final double? maxHeight;
  final Widget Function(BuildContext, double, Widget)? surfaceBuilder;

  @override
  Widget build(BuildContext context) => NexioActionDropdown(
    title: title,
    subtitle: subtitle,
    detail: options[value],
    haptics: haptics,
    width: width,
    maxHeight: maxHeight,
    surfaceBuilder: surfaceBuilder,
    items: [
      if (onChanged != null)
        for (final option in options.entries)
          NexioMenuItem(
            option.value,
            () {
              if (option.key != value) onChanged!(option.key);
            },
            selected: option.key == value,
            summary: summaries?[option.key],
          ),
    ],
  );
}

/// Menu of actions for a preference without a selected value. An empty list
/// disables the trigger while keeping the row in place.
class NexioActionDropdown extends StatelessWidget {
  const NexioActionDropdown({
    super.key,
    required this.title,
    required this.items,
    this.subtitle,
    this.detail,
    this.haptics = true,
    this.width = 200,
    this.maxHeight,
    this.surfaceBuilder,
  });

  final String title;
  final String? subtitle, detail;
  final List<NexioMenuItem> items;
  final bool haptics;
  final double width;
  final double? maxHeight;
  final Widget Function(BuildContext, double, Widget)? surfaceBuilder;

  @override
  Widget build(BuildContext context) {
    final enabled = items.isNotEmpty;
    final trigger = NexioTile(
      title,
      subtitle: subtitle,
      detail: detail,
      detailFlex: 3,
      enabled: enabled,
      trailing: Align(
        widthFactor: .625,
        heightFactor: 1,
        child: NexioIcon(
          NexioSymbol.arrowUpDown,
          size: 16,
          color: enabled
              ? NexioContentColors.of(context).actions
              : Theme.of(context).disabledColor,
        ),
      ),
    );
    if (!enabled) return trigger;
    return NexioMorphMenu(
      label: '',
      width: width,
      haptics: haptics,
      keepTriggerVisible: true,
      maxHeight: maxHeight,
      anchorPadding: const EdgeInsetsDirectional.only(
        top: 12,
        bottom: 12,
        end: 8,
      ),
      surfaceBuilder: surfaceBuilder,
      items: items,
      child: trigger,
    );
  }
}
