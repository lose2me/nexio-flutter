part of 'nexio_ui.dart';

/// A borderless number editor for a slider or preference row. The parent
/// owns the committed value. Temporary input such as "-" stays local.
class NexioInlineNumber extends StatefulWidget {
  const NexioInlineNumber({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.label,
    this.showPlus = false,
  }) : assert(min <= value && value <= max);

  final int value, min, max;
  final String label;
  final bool showPlus;
  final ValueChanged<int> onChanged;

  @override
  State<NexioInlineNumber> createState() => _InlineNumberState();
}

class _InlineNumberState extends State<NexioInlineNumber> {
  String get display => widget.showPlus && widget.value > 0
      ? '+${widget.value}'
      : widget.value.toString();
  late final controller = TextEditingController(text: display);
  final focus = FocusNode();

  @override
  void initState() {
    super.initState();
    focus.addListener(_focusChanged);
  }

  void _focusChanged() {
    if (focus.hasFocus) {
      controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: controller.text.length,
      );
    } else {
      controller.text = display;
    }
  }

  @override
  void didUpdateWidget(NexioInlineNumber oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!focus.hasFocus && controller.text != display)
      controller.text = display;
  }

  void _edit(String text) {
    final input = double.tryParse(text.replaceAll(',', '.'));
    if (input == null || !input.isFinite) return;
    final value = input.clamp(widget.min, widget.max).round();
    if (value != widget.value) widget.onChanged(value);
  }

  @override
  void dispose() {
    focus.dispose();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.label,
      child: SizedBox(
        width: MediaQuery.textScalerOf(context).scale(56),
        child: TextField(
          controller: controller,
          focusNode: focus,
          onChanged: _edit,
          onTapOutside: (_) => focus.unfocus(),
          keyboardType: TextInputType.numberWithOptions(
            signed: widget.min < 0,
            decimal: true,
          ),
          textInputAction: TextInputAction.done,
          inputFormatters: [LengthLimitingTextInputFormatter(8)],
          autocorrect: false,
          enableSuggestions: false,
          textAlign: TextAlign.end,
          style: DefaultTextStyle.of(context).style,
          decoration: const InputDecoration.collapsed(hintText: null),
        ),
      ),
    );
  }
}
