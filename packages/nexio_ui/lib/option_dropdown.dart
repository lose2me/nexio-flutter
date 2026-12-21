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
    this.haptics = true,
    this.width = 200,
    this.surfaceBuilder,
  });

  final String title;
  final String? subtitle;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T>? onChanged;
  final bool haptics;
  final double width;
  final Widget Function(BuildContext, double, Widget)? surfaceBuilder;

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null && options.isNotEmpty;
    final trigger = NexioTile(
      title,
      subtitle: subtitle,
      detail: options[value],
      detailFlex: subtitle == null ? 3 : 2,
      enabled: enabled,
      trailing: Icon(
        Icons.unfold_more_rounded,
        size: 20,
        color: Theme.of(context).hintColor,
      ),
    );
    if (!enabled) return trigger;
    return NexioMorphMenu(
      label: '',
      width: width,
      haptics: haptics,
      keepTriggerVisible: true,
      anchorPadding: const EdgeInsetsDirectional.only(
        top: 12,
        bottom: 12,
        end: 8,
      ),
      surfaceBuilder: surfaceBuilder,
      items: [
        for (final option in options.entries)
          NexioMenuItem(option.value, () {
            if (option.key != value) onChanged!(option.key);
          }, selected: option.key == value),
      ],
      child: trigger,
    );
  }
}
