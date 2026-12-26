part of 'nexio_ui.dart';

/// An inset label stays centered until text is entered. A focus change
/// animates the outline independently, without moving the cursor.
class NexioTextField extends StatefulWidget {
  const NexioTextField({
    super.key,
    this.label = '',
    this.controller,
    this.initialValue,
    this.focusNode,
    this.onChanged,
    this.onSubmitted,
    this.validator,
    this.errorText,
    this.inDialog = false,
    this.autofocus = false,
    this.readOnly = false,
    this.keyboardType,
    this.textInputAction,
    this.enableSuggestions = true,
    this.maxLines = 1,
    this.maxLength,
  }) : assert(controller == null || initialValue == null);

  final String label;
  final String? initialValue, errorText;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged, onSubmitted;
  final FormFieldValidator<String>? validator;
  final bool inDialog, autofocus, readOnly, enableSuggestions;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final int maxLines;
  final int? maxLength;

  @override
  State<NexioTextField> createState() => _NexioTextFieldState();
}

class _NexioTextFieldState extends State<NexioTextField> {
  TextEditingController? _local;
  TextEditingController get _controller => widget.controller ?? _local!;
  late bool _hasText;

  @override
  void initState() {
    super.initState();
    _bind(widget.initialValue ?? '');
  }

  void _bind(String value) {
    if (widget.controller == null) {
      // Nexio's initial edit starts before the existing text. Flutter's
      // default invalid selection moves to the end when focus arrives.
      _local = TextEditingController.fromValue(
        TextEditingValue(
          text: value,
          selection: const TextSelection.collapsed(offset: 0),
        ),
      );
    }
    _hasText = _controller.text.isNotEmpty;
    _controller.addListener(_trackLabel);
  }

  void _trackLabel() {
    final filled = _controller.text.isNotEmpty;
    if (filled != _hasText) setState(() => _hasText = filled);
  }

  @override
  void didUpdateWidget(NexioTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller == oldWidget.controller) return;
    final previous = oldWidget.controller ?? _local!;
    previous.removeListener(_trackLabel);
    final text = previous.text;
    _local?.dispose();
    _local = null;
    _bind(text);
  }

  @override
  void dispose() {
    _controller.removeListener(_trackLabel);
    _local?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = widget.label;
    final scaled = MediaQuery.textScalerOf(context).scale(10);
    final lift = math.max(8.0, scaled * .7);
    final padding = math.max(16.0, lift + 6);
    final offset = _hasText && label.isNotEmpty ? lift : 0.0;
    final dark = scheme.brightness == Brightness.dark;
    OutlineInputBorder outline(Color color) => OutlineInputBorder(
      gapPadding: 0,
      borderRadius: BorderRadius.circular(20),
      borderSide: BorderSide(color: color, width: 2),
    );
    return Semantics(
      label: label.isEmpty ? null : label,
      child: Stack(
        children: [
          TextFormField(
            controller: _controller,
            focusNode: widget.focusNode,
            readOnly: widget.readOnly,
            autofocus: widget.autofocus,
            onChanged: widget.onChanged,
            onFieldSubmitted: widget.onSubmitted,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            enableSuggestions: widget.enableSuggestions,
            autocorrect: widget.enableSuggestions,
            enableIMEPersonalizedLearning: widget.enableSuggestions,
            style: TextStyle(
              fontSize: 17,
              height: 1.4,
              letterSpacing: 0,
              color: scheme.onSurface,
            ),
            textAlignVertical: TextAlignVertical.top,
            minLines: 1,
            maxLines: widget.maxLines,
            maxLength: widget.maxLength,
            validator: widget.validator,
            decoration: InputDecoration(
              counterText: '',
              errorMaxLines: 3,
              errorText: widget.errorText,
              // Preserve asymmetric inset padding when the label floats.
              // Material centers text in an uncollapsed outline.
              isCollapsed: true,
              isDense: true,
              contentPadding: EdgeInsets.fromLTRB(
                16,
                padding + offset,
                16,
                padding - offset,
              ),
              filled: true,
              fillColor: widget.inDialog
                  ? (dark ? const Color(0x1affffff) : const Color(0x0f000000))
                  : scheme.secondaryContainer,
              hoverColor: Colors.transparent,
              border: outline(Colors.transparent),
              enabledBorder: outline(Colors.transparent),
              focusedBorder: outline(scheme.primary),
              errorBorder: outline(scheme.error),
              focusedErrorBorder: outline(scheme.error),
            ),
          ),
          if (label.isNotEmpty)
            TweenAnimationBuilder<double>(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              tween: Tween(end: _hasText ? 1.0 : 0.0),
              builder: (context, value, _) => PositionedDirectional(
                start: 16,
                end: 16,
                top: padding - value * lift,
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17 - 7 * value,
                        height: 1.4,
                        letterSpacing: 0,
                        color: NexioContentColors.of(context).actions,
                        fontWeight: FontWeight.w500,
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
}
