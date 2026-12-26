part of 'nexio_ui.dart';

/// The date always reflects the three rows nearest the wheel centres,
/// including when the user confirms before a fling comes to rest.
class NexioDateController extends ChangeNotifier {
  NexioDateController(
    DateTime initial, {
    int firstYear = 1900,
    int lastYear = 2200,
    bool wrapYear = false,
  }) : assert(firstYear <= lastYear),
       year = NexioPickerController(
         min: firstYear,
         max: lastYear,
         initial: initial.year,
         wrap: wrapYear,
       ),
       month = NexioPickerController(
         min: 1,
         max: 12,
         initial: initial.month,
         wrap: true,
       ) {
    _day = _newDay(initial.day);
    year.addListener(_updateMonth);
    month.addListener(_updateMonth);
  }

  final NexioPickerController year, month;
  late NexioPickerController _day;
  NexioPickerController get day => _day;
  int get _max => DateTime.utc(year.value, month.value + 1, 0).day;
  DateTime get value =>
      DateTime(year.value, month.value, math.min(_max, day.value));

  NexioPickerController _newDay(int initial) =>
      NexioPickerController(min: 1, max: _max, initial: initial, wrap: true);

  void _updateMonth() {
    if (day.max == _max) return;
    final previous = day;
    _day = _newDay(previous.value);
    // The old scrollable still owns its position until the next layout.
    WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
    notifyListeners();
  }

  @override
  void dispose() {
    year.dispose();
    month.dispose();
    day.dispose();
    super.dispose();
  }
}

enum NexioDateField { year, month, day }

/// Months and days wrap. Years wrap when requested by the controller. [showYear] is false for annual
/// events, in which case the controller's initial year determines leap days.
class NexioDatePicker extends StatelessWidget {
  const NexioDatePicker({
    super.key,
    required this.controller,
    this.showYear = true,
    this.haptics = true,
    this.format,
    this.label,
    this.itemHeight = 60,
  });
  final NexioDateController controller;
  final bool showYear, haptics;
  final String Function(NexioDateField field, int value)? format;
  final String Function(NexioDateField field)? label;
  final double itemHeight;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w600,
      color: Theme.of(context).colorScheme.onSurface,
    );
    final fields = [
      if (showYear) NexioDateField.year,
      NexioDateField.month,
      NexioDateField.day,
    ];
    String text(NexioDateField f, int i) => format?.call(f, i) ?? '$i';
    // Give every column the same horizontal padding so the wider year label
    // doesn't pull the whole group off centre. Avoid measuring 300 years.
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    );
    double measure(NexioDateField field) {
      final samples = switch (field) {
        NexioDateField.year => [
          controller.year.min,
          controller.year.max,
          controller.year.value,
        ],
        NexioDateField.month => List.generate(12, (i) => i + 1),
        NexioDateField.day => [8, 18, 28, 30, 31],
      };
      double width = 1;
      for (final i in samples) {
        painter.text = TextSpan(text: text(field, i), style: style);
        painter.layout();
        width = math.max(width, painter.width * 1.135);
      }
      return width;
    }

    final widths = fields.map(measure).toList();
    painter.dispose();
    final sum = widths.reduce((a, b) => a + b);
    return LayoutBuilder(
      builder: (context, box) {
        final space = box.hasBoundedWidth
            ? box.maxWidth
            : sum + 48 * fields.length;
        final extra = math.max(0.0, space - sum) / fields.length;
        final factor = math.min(1.0, space / sum);
        return ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final wheels = [
              if (showYear) controller.year,
              controller.month,
              controller.day,
            ];
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int i = 0; i < fields.length; i++)
                  SizedBox(
                    width: widths[i] * factor + extra,
                    child: NexioNumberPicker(
                      key: ObjectKey(wheels[i]),
                      controller: wheels[i],
                      itemHeight: itemHeight,
                      haptics: haptics,
                      label: label?.call(fields[i]) ?? fields[i].name,
                      textStyle: style,
                      format: (v) => text(fields[i], v),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}
