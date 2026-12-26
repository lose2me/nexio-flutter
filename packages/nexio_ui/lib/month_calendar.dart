// Flutter adaptation of NexioUI DateRangeCalendar and DualDateCalendar.
part of 'nexio_ui.dart';

enum NexioDateMode { single, range, dual }

/// A Monday-first civil calendar. In range mode a null second date means
/// the next tap completes the interval. In dual mode both dates are independent.
class NexioMonthCalendar extends StatefulWidget {
  const NexioMonthCalendar({
    super.key,
    required this.first,
    required this.onChanged,
    this.second,
    this.mode = NexioDateMode.single,
    this.firstYear = 1900,
    this.lastYear = 2200,
    this.editSecond = false,
    this.showHeader = true,
    this.padding = const EdgeInsets.all(12),
    this.monthLabel,
    this.dateLabel,
    this.weekdayLabel,
    this.separator = '–',
    this.secondColor = const Color(0xff34c759),
  }) : assert(firstYear <= lastYear);

  final DateTime first;
  final DateTime? second;
  final NexioDateMode mode;
  final void Function(DateTime first, DateTime? second) onChanged;
  final int firstYear, lastYear;
  final bool editSecond, showHeader;
  final EdgeInsetsGeometry padding;
  final String Function(DateTime date)? monthLabel, dateLabel;
  final String Function(int weekday)? weekdayLabel;
  final String separator;
  final Color secondColor;

  @override
  State<NexioMonthCalendar> createState() => _MonthState();
}

class _MonthState extends State<NexioMonthCalendar> {
  late DateTime month = DateTime(widget.first.year, widget.first.month);
  double slide = 1;
  late bool editingSecond = widget.editSecond;

  void select(DateTime date) {
    final first = DateUtils.dateOnly(widget.first);
    switch (widget.mode) {
      case NexioDateMode.single:
        widget.onChanged(date, date);
      case NexioDateMode.range:
        if (widget.second != null) {
          widget.onChanged(date, null);
        } else if (date.isBefore(first)) {
          widget.onChanged(date, first);
        } else {
          widget.onChanged(first, date);
        }
      case NexioDateMode.dual:
        if (editingSecond) {
          widget.onChanged(first, date);
        } else {
          if (widget.second == null) setState(() => editingSecond = true);
          widget.onChanged(date, widget.second);
        }
    }
  }

  Widget nav(int direction, String label) {
    final target = DateTime(month.year, month.month + direction);
    final allowed =
        target.year >= widget.firstYear && target.year <= widget.lastYear;
    return SizedBox.square(
      dimension: 40,
      child: NexioPress(
        label: label,
        onTap: allowed
            ? () => setState(() {
                slide = direction.toDouble();
                month = target;
              })
            : null,
        child: Center(
          child: NexioIcon(
            direction < 0
                ? NexioSymbol.chevronBackward
                : NexioSymbol.chevronForward,
            color: allowed
                ? NexioContentColors.of(context).summary
                : Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: .20),
            size: 20,
          ),
        ),
      ),
    );
  }

  Widget role(bool secondary, String text) {
    final active = editingSecond == secondary;
    final color = secondary
        ? widget.secondColor
        : Theme.of(context).colorScheme.primary;
    return Flexible(
      child: Semantics(
        selected: active,
        child: NexioPress(
          onTap: () => setState(() => editingSecond = secondary),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: active ? color : color.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(26),
            ),
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: active ? Colors.white : color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = MaterialLocalizations.of(context);
    final label = widget.dateLabel ?? l.formatShortMonthDay;
    const duration = Duration(milliseconds: 240);
    final visible = widget.showHeader
        ? month
        : DateTime(widget.first.year, widget.first.month);
    final grid = _MonthGrid(
      key: ValueKey(visible),
      month: visible,
      calendar: widget,
      select: select,
    );
    return Padding(
      padding: widget.padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.showHeader) ...[
            Row(
              children: [
                nav(-1, l.previousMonthTooltip),
                Expanded(
                  child: Text(
                    (widget.monthLabel ?? l.formatMonthYear)(month),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                nav(1, l.nextMonthTooltip),
              ],
            ),
            const SizedBox(height: 6),
          ],
          if (!widget.showHeader || MediaQuery.disableAnimationsOf(context))
            grid
          else
            ClipRect(
              child: AnimatedSize(
                duration: duration,
                alignment: Alignment.topCenter,
                child: AnimatedSwitcher(
                  duration: duration,
                  transitionBuilder: (child, animation) {
                    final item = (child.key as ValueKey<DateTime>).value;
                    final direction = item == month ? slide : -slide;
                    return _MonthSlide(
                      animation: animation,
                      direction: direction,
                      child: child,
                    );
                  },
                  child: grid,
                ),
              ),
            ),
          if (widget.mode == NexioDateMode.dual)
            Padding(
              padding: const EdgeInsets.only(top: 9),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  role(false, label(widget.first)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      widget.separator,
                      style: TextStyle(
                        fontSize: 13,
                        color: NexioContentColors.of(context).summary,
                      ),
                    ),
                  ),
                  role(
                    true,
                    widget.second == null
                        ? l.datePickerHelpText
                        : label(widget.second!),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _MonthSlide extends AnimatedWidget {
  const _MonthSlide({
    required Animation<double> animation,
    required this.direction,
    required this.child,
  }) : super(listenable: animation);
  final double direction;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final t = (listenable as Animation<double>).value;
    return FractionalTranslation(
      translation: Offset(
        direction * (1 - Curves.fastOutSlowIn.transform(t)),
        0,
      ),
      child: Opacity(opacity: (t * 1.2).clamp(0, 1), child: child),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    super.key,
    required this.month,
    required this.calendar,
    required this.select,
  });
  final DateTime month;
  final NexioMonthCalendar calendar;
  final ValueChanged<DateTime> select;

  @override
  Widget build(BuildContext context) {
    final l = MaterialLocalizations.of(context);
    final leading = month.weekday - 1;
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    final scheme = Theme.of(context).colorScheme;
    final first = DateUtils.dateOnly(calendar.first);
    final second = calendar.second == null
        ? null
        : DateUtils.dateOnly(calendar.second!);

    Widget day(int number) {
      if (number < 1 || number > days) return const SizedBox.shrink();
      final date = DateTime(month.year, month.month, number);
      final start = date == first;
      final end =
          calendar.mode != NexioDateMode.single &&
          DateUtils.isSameDay(date, second);
      final band =
          calendar.mode == NexioDateMode.range &&
          second != null &&
          first.isBefore(second) &&
          !date.isBefore(first) &&
          !date.isAfter(second);
      final active = start || end;
      final color = !start && calendar.mode == NexioDateMode.dual
          ? calendar.secondColor
          : scheme.primary;
      return Semantics(
        selected: active || band,
        child: NexioPress(
          label: l.formatFullDate(date),
          onTap: () => select(date),
          child: SizedBox(
            height: 40,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (band)
                  Align(
                    alignment: start
                        ? AlignmentDirectional.centerEnd
                        : end
                        ? AlignmentDirectional.centerStart
                        : Alignment.center,
                    child: FractionallySizedBox(
                      widthFactor: active ? .5 : 1,
                      child: Container(
                        height: 34,
                        color: scheme.primary.withValues(alpha: .12),
                      ),
                    ),
                  ),
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: active
                      ? BoxDecoration(color: color, shape: BoxShape.circle)
                      : null,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '$number',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                        color: active
                            ? Colors.white
                            : band
                            ? scheme.primary
                            : scheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            for (int i = 1; i <= 7; i++)
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    calendar.weekdayLabel?.call(i) ?? l.narrowWeekdays[i % 7],
                    style: TextStyle(
                      color: NexioContentColors.of(context).summary,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        for (int i = 1 - leading; i <= days; i += 7) ...[
          if (i > 1 - leading) const SizedBox(height: 2),
          Row(
            children: [for (int j = 0; j < 7; j++) Expanded(child: day(i + j))],
          ),
        ],
      ],
    );
  }
}
