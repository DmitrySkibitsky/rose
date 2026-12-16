import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import '../core/temporal.dart';
import '../l10n/l10n.dart';
import 'grid_style.dart';

/// Gives a [TemporalPicker] the keyboard, once it is built.
final class TemporalPickerController() {
  _TemporalPickerState? _state;

  /// The calendar takes the keyboard, or the hours without one.
  void enter() => _state?._enter();
}

/// The panel under a date or time cell's editor: a calendar, the time of
/// day, or both, in the grid's font. The editor keeps the keyboard for
/// typing the value until [controller] sends it here: the arrows walk the
/// calendar's days and Tab goes on to the time fields. Shape, fill and
/// shadow are the theme's popup menu's.
class const TemporalPicker({
  super.key,
  required final TemporalKind kind,
  final TemporalPickerController? controller,

  /// The editor's value, or null when its text is not one: the panel then
  /// shows the current time and changes nothing until a pick.
  required final TemporalValue? value,
  required final GridStyle style,
  required final ValueChanged<TemporalValue> onChanged,
  required final VoidCallback onClose,
}) extends StatefulWidget {
  @override
  State<TemporalPicker> createState() => _TemporalPickerState();
}

class _TemporalPickerState() extends State<TemporalPicker> {
  final List<FocusNode> _timeFocus = [
    for (final label in const ['Hours', 'Minutes', 'Seconds'])
      FocusNode(debugLabel: label),
  ];
  final _calendarFocus = FocusNode(debugLabel: 'Calendar');

  @override
  void initState() {
    super.initState();
    widget.controller?._state = this;
  }

  @override
  void didUpdateWidget(TemporalPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller?._state == this) {
        oldWidget.controller?._state = null;
      }
      widget.controller?._state = this;
    }
  }

  @override
  void dispose() {
    if (widget.controller?._state == this) widget.controller?._state = null;
    for (final node in _timeFocus) {
      node.dispose();
    }
    _calendarFocus.dispose();
    super.dispose();
  }

  void _enter() =>
      (widget.kind.hasDate ? _calendarFocus : _timeFocus.first).requestFocus();

  /// Tab and Shift+Tab go from the calendar to the time fields and from
  /// field to field; past the first or the last they are left to the
  /// editor (which ends the edit like Tab in it).
  bool _tab(int from, {required bool back}) {
    final to = from + (back ? -1 : 1);
    if (to < 0 && widget.kind.hasDate) {
      _calendarFocus.requestFocus();
      return true;
    }
    if (to < 0 || to >= _timeFocus.length) return false;
    _timeFocus[to].requestFocus();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final menu = theme.popupMenuTheme;
    final style = widget.style;
    final kind = widget.kind;
    final onChanged = widget.onChanged;
    final metrics = _Metrics(style.fontSize);
    final shown = widget.value ?? TemporalValue.of(DateTime.now());
    Widget unit(
      int index,
      int value,
      int count,
      TemporalValue Function(int) set,
    ) => _TimeUnit(
      value: value,
      count: count,
      metrics: metrics,
      style: style,
      focusNode: _timeFocus[index],
      onChanged: (v) => onChanged(set(v)),
      onTab: ({required back}) => _tab(index, back: back),
    );
    return Material(
      color: menu.color ?? theme.colorScheme.surfaceContainerLow,
      elevation: menu.elevation ?? 3,
      shape:
          menu.shape ??
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      clipBehavior: .antiAlias,
      child: DefaultTextStyle(
        style: _textStyle(style),
        child: IconTheme(
          data: IconThemeData(size: metrics.icon, color: style.mutedText),
          child: Padding(
            padding: EdgeInsets.all(metrics.gap),
            // As wide as the widest part: the days, the month's name or
            // the row of buttons and time in a wide font.
            child: IntrinsicWidth(
              child: Column(
                mainAxisSize: .min,
                crossAxisAlignment: .stretch,
                children: [
                  if (kind.hasDate) ...[
                    _Calendar(
                      selected: shown.date,
                      metrics: metrics,
                      style: style,
                      focusNode: _calendarFocus,
                      onTab: ({required back}) =>
                          !back && kind.hasTime && _tab(-1, back: false),
                      onPicked: (d) => onChanged(
                        shown.copyWith(
                          year: d.year,
                          month: d.month,
                          day: d.day,
                        ),
                      ),
                    ),
                    Divider(height: metrics.gap * 2 + 1),
                  ],
                  Row(
                    children: [
                      _FlatButton(
                        onTap: () => onChanged(shown.now()),
                        child: Text(
                          kind.hasTime
                              ? context.l10n.pickerNow
                              : context.l10n.pickerToday,
                          style: TextStyle(color: theme.colorScheme.primary),
                        ),
                      ),
                      const Spacer(),
                      if (kind.hasTime) ...[
                        unit(0, shown.hour, 24, (v) => shown.copyWith(hour: v)),
                        const _Colon(),
                        unit(
                          1,
                          shown.minute,
                          60,
                          (v) => shown.copyWith(minute: v),
                        ),
                        const _Colon(),
                        unit(
                          2,
                          shown.second,
                          60,
                          (v) => shown.copyWith(second: v),
                        ),
                        const Spacer(),
                      ],
                      _FlatButton(
                        tooltip: context.l10n.pickerCloseTooltip,
                        onTap: widget.onClose,
                        child: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The grid's text: its font, without the theme's letter spacing.
TextStyle _textStyle(GridStyle style) => TextStyle(
  fontFamily: style.fontFamily,
  fontSize: style.fontSize,
  color: style.text,
  letterSpacing: 0,
  fontFeatures: const [FontFeature.tabularFigures()],
);

/// Sizes that follow the grid's font size, in logical pixels.
class _Metrics(double fontSize) {
  this
    : day = Size(
        (fontSize * 2.4).roundToDouble(),
        (fontSize * 1.8).roundToDouble(),
      ),
      icon = (fontSize * 1.25).roundToDouble(),
      gap = (fontSize * 0.5).roundToDouble(),
      digits = (fontSize * 1.4).roundToDouble();

  /// A day of the calendar.
  final Size day;
  final double icon;

  /// Padding of the panel and space between its parts.
  final double gap;

  /// Two digits of a time field.
  final double digits;

  /// The calendar under its title: a row of weekdays and six weeks.
  Size get page => Size(day.width * 7, day.height * 7);
}

/// What the calendar shows under its title.
enum _CalendarView() {
  /// A month's days; the title shows the months of its year.
  days,

  /// A year's months; the title shows years around it.
  months,

  /// Twelve years.
  years,
}

/// Days, months or years, on a page of one size so the panel keeps its
/// size: a click on the title goes up from days to months to years, a
/// click on a year or a month goes down again. The arrows and the mouse
/// wheel turn the pages.
///
/// With the keyboard, a framed day is walked with the arrows, Page Up and
/// Page Down (a month; with Shift, a year), Home and End (the month's first
/// and last day); Enter takes it and goes on to the editor, which ends the
/// edit, as Escape goes on to close the picker.
class const _Calendar({
  required final DateTime selected,
  required final _Metrics metrics,
  required final GridStyle style,
  required final FocusNode focusNode,
  required final ValueChanged<DateTime> onPicked,

  /// Whether Tab (or Shift+Tab with `back`) moved to another field.
  required final bool Function({required bool back}) onTab,
}) extends StatefulWidget {
  @override
  State<_Calendar> createState() => _CalendarState();
}

class _CalendarState() extends State<_Calendar> {
  static const _firstYear = 1;
  static const _lastYear = 9999;

  /// The month whose days are shown; in the other views, its year.
  late DateTime _month = _monthOf(widget.selected);
  _CalendarView _view = _CalendarView.days;

  /// The day the keyboard is on, framed while the calendar has it.
  late DateTime _cursor = DateUtils.dateOnly(widget.selected);

  static DateTime _monthOf(DateTime date) => DateTime(date.year, date.month);

  /// The first of the twelve years shown with [_month]'s.
  int get _pageStart => _month.year - _month.year % 12;

  @override
  void didUpdateWidget(_Calendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A typed or picked date shows its month.
    if (widget.selected != oldWidget.selected) {
      _month = _monthOf(widget.selected);
      _view = _CalendarView.days;
      _cursor = DateUtils.dateOnly(widget.selected);
    }
  }

  /// [_cursor] [months] later, on the same day or the month's last.
  DateTime _monthsAway(int months) {
    final month = DateTime(_cursor.year, _cursor.month + months);
    return DateTime(
      month.year,
      month.month,
      math.min(_cursor.day, DateUtils.getDaysInMonth(month.year, month.month)),
    );
  }

  KeyEventResult _key(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent) return .ignored;
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        keyboard.isMetaPressed) {
      return .ignored;
    }
    final shift = keyboard.isShiftPressed;
    final day = _cursor;
    final DateTime? to = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowLeft => DateTime(
        day.year,
        day.month,
        day.day - 1,
      ),
      LogicalKeyboardKey.arrowRight => DateTime(
        day.year,
        day.month,
        day.day + 1,
      ),
      LogicalKeyboardKey.arrowUp => DateTime(day.year, day.month, day.day - 7),
      LogicalKeyboardKey.arrowDown => DateTime(
        day.year,
        day.month,
        day.day + 7,
      ),
      LogicalKeyboardKey.pageUp => _monthsAway(shift ? -12 : -1),
      LogicalKeyboardKey.pageDown => _monthsAway(shift ? 12 : 1),
      LogicalKeyboardKey.home => DateTime(day.year, day.month),
      LogicalKeyboardKey.end => DateTime(day.year, day.month + 1, 0),
      _ => null,
    };
    if (to != null) {
      if (to.year >= _firstYear && to.year <= _lastYear) {
        setState(() {
          _cursor = to;
          _month = _monthOf(to);
          _view = _CalendarView.days;
        });
      }
      return .handled;
    }
    switch (event.logicalKey) {
      // The editor ends the edit with the value as Enter goes on to it.
      case LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter
          when event is KeyDownEvent:
        widget.onPicked(_cursor);
        return .ignored;
      case LogicalKeyboardKey.space:
        widget.onPicked(_cursor);
        return .handled;
      case LogicalKeyboardKey.tab when event is KeyDownEvent:
        return widget.onTab(back: shift) ? .handled : .ignored;
      default:
        return .ignored;
    }
  }

  void _go(int months) {
    final next = DateTime(_month.year, _month.month + months);
    setState(
      () => _month = next.year < _firstYear
          ? DateTime(_firstYear)
          : next.year > _lastYear
          ? DateTime(_lastYear, 12)
          : next,
    );
  }

  /// Months a page turns by in the current view.
  int get _pageMonths => switch (_view) {
    _CalendarView.days => 1,
    _CalendarView.months => 12,
    _CalendarView.years => 144,
  };

  @override
  Widget build(BuildContext context) {
    final metrics = widget.metrics;
    final localizations = MaterialLocalizations.of(context);
    final l = context.l10n;
    final (title, up) = switch (_view) {
      _CalendarView.days => (
        localizations.formatMonthYear(_month),
        _CalendarView.months,
      ),
      _CalendarView.months => ('${_month.year}', _CalendarView.years),
      _CalendarView.years => ('$_pageStart – ${_pageStart + 11}', null),
    };
    final (previous, next) = switch (_view) {
      _CalendarView.days => (l.previousMonth, l.nextMonth),
      _CalendarView.months => (l.previousYear, l.nextYear),
      _CalendarView.years => (l.earlierYears, l.laterYears),
    };
    Widget arrow(
      String tooltip,
      IconData icon,
      int months, {
      bool visible = true,
    }) => Visibility(
      visible: visible,
      // Hidden, it still takes its room but cannot be clicked.
      maintainSize: true,
      maintainAnimation: true,
      maintainState: true,
      child: _FlatButton(
        size: Size(metrics.icon + 4, metrics.day.height),
        tooltip: tooltip,
        onTap: () => _go(months),
        child: Icon(icon),
      ),
    );
    final calendar = Listener(
      onPointerSignal: (event) {
        if (event is PointerScrollEvent && event.scrollDelta.dy != 0) {
          GestureBinding.instance.pointerSignalResolver.register(
            event,
            (_) => _go((event.scrollDelta.dy > 0 ? 1 : -1) * _pageMonths),
          );
        }
      },
      // As wide as the page whatever the title says, so the panel keeps its
      // width from view to view.
      child: SizedBox(
        width: metrics.page.width,
        child: Column(
          mainAxisSize: .min,
          children: [
            // One layout in every view, so the title keeps its width: the
            // year arrows only show with the days.
            Row(
              children: [
                arrow(
                  l.previousYear,
                  Icons.keyboard_double_arrow_left,
                  -12,
                  visible: _view == _CalendarView.days,
                ),
                arrow(previous, Icons.chevron_left, -_pageMonths),
                Expanded(
                  child: _FlatButton(
                    size: Size(double.infinity, metrics.day.height),
                    tooltip: switch (up) {
                      _CalendarView.months => l.chooseMonth,
                      _CalendarView.years => l.chooseYear,
                      _ => null,
                    },
                    onTap: up == null ? null : () => setState(() => _view = up),
                    child: Text(title, overflow: .ellipsis),
                  ),
                ),
                arrow(next, Icons.chevron_right, _pageMonths),
                arrow(
                  l.nextYear,
                  Icons.keyboard_double_arrow_right,
                  12,
                  visible: _view == _CalendarView.days,
                ),
              ],
            ),
            SizedBox(height: metrics.gap / 2),
            SizedBox.fromSize(
              size: metrics.page,
              child: switch (_view) {
                _CalendarView.days => _days(context),
                _CalendarView.months => _months(context),
                _CalendarView.years => _years(context),
              },
            ),
          ],
        ),
      ),
    );
    return Focus(
      focusNode: widget.focusNode,
      onKeyEvent: _key,
      // The framed day shows that the calendar has the keyboard.
      onFocusChange: (focused) => setState(() {
        if (focused) {
          _month = _monthOf(_cursor);
          _view = _CalendarView.days;
        }
      }),
      child: Semantics(
        label: widget.focusNode.hasFocus
            ? localizations.formatFullDate(_cursor)
            : null,
        child: calendar,
      ),
    );
  }

  /// A cell of the calendar: the chosen one filled, the current one framed,
  /// one outside the page muted.
  Widget _cell({
    required Size size,
    required String text,
    required bool chosen,
    required bool current,
    bool muted = false,
    bool cursor = false,
    VoidCallback? onTap,
  }) {
    final colors = Theme.of(context).colorScheme;
    final style = widget.style;
    return _FlatButton(
      size: size,
      fill: chosen
          ? colors.primary
          : cursor
          ? colors.chosenItem
          : null,
      border: cursor
          ? (chosen ? colors.onSurface : colors.primary)
          : !chosen && current
          ? colors.primary
          : null,
      borderWidth: cursor ? 2 : 1,
      onTap: onTap,
      child: Text(
        text,
        style: TextStyle(
          color: chosen
              ? colors.onPrimary
              : muted
              ? style.mutedText.withValues(alpha: 0.6)
              : style.text,
        ),
      ),
    );
  }

  Widget _days(BuildContext context) {
    final metrics = widget.metrics;
    final localizations = MaterialLocalizations.of(context);
    final firstWeekday = localizations.firstDayOfWeekIndex;
    // Days of the previous month before the first, in DateTime's numbering
    // (Monday 1 … Sunday 7) against the locale's first day (Sunday 0).
    final lead = (_month.weekday % 7 - firstWeekday + 7) % 7;
    final today = DateUtils.dateOnly(DateTime.now());
    Widget day(int index) {
      final date = DateTime(_month.year, _month.month, 1 - lead + index);
      return _cell(
        size: metrics.day,
        text: '${date.day}',
        chosen: DateUtils.isSameDay(date, widget.selected),
        current: date == today,
        muted: date.month != _month.month,
        cursor: widget.focusNode.hasFocus && date == _cursor,
        onTap: () => widget.onPicked(date),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              SizedBox.fromSize(
                size: metrics.day,
                child: Center(
                  child: Text(
                    localizations.narrowWeekdays[(firstWeekday + i) % 7],
                    style: TextStyle(color: widget.style.mutedText),
                  ),
                ),
              ),
          ],
        ),
        for (var week = 0; week < 6; week++)
          Row(children: [for (var d = 0; d < 7; d++) day(week * 7 + d)]),
      ],
    );
  }

  /// Twelve cells in four rows of three, filling the page.
  Widget _twelve(Widget Function(int index, Size size) cell) {
    final page = widget.metrics.page;
    // Cells keep apart, so the chosen one is no slab across the page.
    final inset = widget.metrics.gap;
    final size = Size(page.width / 3 - inset * 2, page.height / 4 - inset * 2);
    return Column(
      children: [
        for (var row = 0; row < 4; row++)
          Row(
            children: [
              for (var c = 0; c < 3; c++)
                Padding(
                  padding: EdgeInsets.all(inset),
                  child: cell(row * 3 + c, size),
                ),
            ],
          ),
      ],
    );
  }

  Widget _months(BuildContext context) {
    final now = DateTime.now();
    final year = _month.year;
    // The locale's abbreviated month names.
    final month = DateFormat.MMM(Localizations.localeOf(context).toString());
    return _twelve(
      (index, size) => _cell(
        size: size,
        text: month.format(DateTime(2000, index + 1)),
        chosen:
            widget.selected.year == year && widget.selected.month == index + 1,
        current: now.year == year && now.month == index + 1,
        onTap: () => setState(() {
          _month = DateTime(year, index + 1);
          _view = _CalendarView.days;
        }),
      ),
    );
  }

  Widget _years(BuildContext context) {
    final now = DateTime.now();
    return _twelve((index, size) {
      final year = _pageStart + index;
      if (year < _firstYear || year > _lastYear) {
        return SizedBox.fromSize(size: size);
      }
      return _cell(
        size: size,
        text: '$year',
        chosen: widget.selected.year == year,
        current: now.year == year,
        onTap: () => setState(() {
          _month = DateTime(year, _month.month);
          _view = _CalendarView.months;
        }),
      );
    });
  }
}

/// Hours, minutes or seconds in a small frame: typed, or stepped through
/// [count] values with its arrows, the mouse wheel or Up and Down,
/// wrapping around. A typed number applies at once when it is in range.
class const _TimeUnit({
  required final int value,
  required final int count,
  required final _Metrics metrics,
  required final GridStyle style,
  required final FocusNode focusNode,
  required final ValueChanged<int> onChanged,

  /// Whether Tab (or Shift+Tab with `back`) moved to another field.
  required final bool Function({required bool back}) onTab,
}) extends StatefulWidget {
  @override
  State<_TimeUnit> createState() => _TimeUnitState();
}

class _TimeUnitState() extends State<_TimeUnit> {
  late final TextEditingController _text = TextEditingController(
    text: _padded(widget.value),
  );

  static String _padded(int value) => value.toString().padLeft(2, '0');

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_focusChanged);
  }

  @override
  void didUpdateWidget(_TimeUnit oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode.removeListener(_focusChanged);
      widget.focusNode.addListener(_focusChanged);
    }
    // A value set elsewhere (the arrows, the editor) replaces the text; a
    // typed one stays as typed until the field is left.
    if (int.tryParse(_text.text) != widget.value) {
      _show(selectAll: widget.focusNode.hasFocus);
    }
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_focusChanged);
    _text.dispose();
    super.dispose();
  }

  void _show({required bool selectAll}) {
    final text = _padded(widget.value);
    _text.value = TextEditingValue(
      text: text,
      selection: selectAll
          ? TextSelection(baseOffset: 0, extentOffset: text.length)
          : TextSelection.collapsed(offset: text.length),
    );
  }

  void _focusChanged() {
    setState(() {});
    _show(selectAll: widget.focusNode.hasFocus);
  }

  void _step(int by) => widget.onChanged((widget.value + by) % widget.count);

  int? get _typed {
    final typed = int.tryParse(_text.text);
    return typed != null && typed < widget.count ? typed : null;
  }

  KeyEventResult _key(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent) return .ignored;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowUp:
        _step(1);
      case LogicalKeyboardKey.arrowDown:
        _step(-1);
      case LogicalKeyboardKey.tab when event is KeyDownEvent:
        final back = HardwareKeyboard.instance.isShiftPressed;
        return widget.onTab(back: back) ? .handled : .ignored;
      default:
        return .ignored;
    }
    return .handled;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final metrics = widget.metrics;
    final height = metrics.day.height;
    final invalid = _text.text.isNotEmpty && _typed == null;
    // Each arrow takes half the field inside its 1-pixel frame.
    final half = Size(metrics.icon, (height - 2) / 2);
    Widget arrow({required bool up}) => _FlatButton(
      key: ValueKey(up ? 'up' : 'down'),
      size: half,
      onTap: () => _step(up ? 1 : -1),
      child: CustomPaint(
        size: half,
        painter: _Arrow(up: up, color: widget.style.mutedText),
      ),
    );
    return Listener(
      onPointerSignal: (event) {
        if (event is PointerScrollEvent && event.scrollDelta.dy != 0) {
          GestureBinding.instance.pointerSignalResolver.register(
            event,
            (_) => _step(event.scrollDelta.dy < 0 ? 1 : -1),
          );
        }
      },
      child: Container(
        height: height,
        padding: EdgeInsets.only(left: metrics.gap / 2),
        decoration: BoxDecoration(
          color: widget.style.background,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: widget.focusNode.hasFocus
                ? colors.primary
                : colors.outlineVariant,
          ),
        ),
        child: Row(
          mainAxisSize: .min,
          children: [
            SizedBox(
              width: metrics.digits,
              child: Focus(
                onKeyEvent: _key,
                canRequestFocus: false,
                skipTraversal: true,
                child: TextField(
                  controller: _text,
                  focusNode: widget.focusNode,
                  textAlign: .center,
                  style: _textStyle(widget.style)
                      .copyWith(color: invalid ? colors.error : null),
                  cursorHeight: widget.style.fontSize + 2,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(2),
                  ],
                  onChanged: (_) {
                    setState(() {});
                    final typed = _typed;
                    if (typed != null && typed != widget.value) {
                      widget.onChanged(typed);
                    }
                  },
                  // An emptied field shows the value again when it is left.
                  decoration: InputDecoration(
                    isCollapsed: true,
                    hintText: _padded(widget.value),
                    hintStyle: _textStyle(widget.style)
                        .copyWith(color: colors.outline),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
              ),
            ),
            Column(
              mainAxisSize: .min,
              children: [arrow(up: true), arrow(up: false)],
            ),
          ],
        ),
      ),
    );
  }
}

/// A small triangle pointing up or down, drawn next to the middle of the
/// field so the pair sits around the digits: icon glyphs carry their own
/// margins and leave the pair off centre.
class const _Arrow({required final bool up, required final Color color})
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final width = (size.width * 0.5).roundToDouble();
    final height = width / 2;
    const gap = 1.5;
    final left = (size.width - width) / 2;
    final path = up
        ? (Path()
            ..moveTo(left, size.height - gap)
            ..lineTo(left + width, size.height - gap)
            ..lineTo(left + width / 2, size.height - gap - height))
        : (Path()
            ..moveTo(left, gap)
            ..lineTo(left + width, gap)
            ..lineTo(left + width / 2, gap + height));
    canvas.drawPath(path..close(), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Arrow oldDelegate) =>
      oldDelegate.up != up || oldDelegate.color != color;
}

class const _Colon() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 2),
    child: Text(':'),
  );
}

/// A flat, rounded target: a day, an arrow, a text button. Without [size]
/// it fits its child with a little padding. It never takes the keyboard.
class const _FlatButton({
  super.key,

  /// Null shows the child without reacting to the mouse.
  required final VoidCallback? onTap,
  required final Widget child,
  final Size? size,
  final Color? fill,
  final Color? border,
  final double borderWidth = 1,
  final String? tooltip,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(4);
    Widget button = Material(
      color: fill ?? Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: border == null
            ? BorderSide.none
            : BorderSide(color: border!, width: borderWidth),
      ),
      child: InkWell(
        mouseCursor: WidgetStateMouseCursor.clickable,
        borderRadius: radius,
        canRequestFocus: false,
        onTap: onTap,
        child: size == null
            ? Padding(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: child,
              )
            : SizedBox.fromSize(
                size: size,
                child: Center(child: child),
              ),
      ),
    );
    if (tooltip != null) button = Tooltip(message: tooltip, child: button);
    return button;
  }
}
