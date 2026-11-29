import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import '../../core/time/format.dart';
import 'knect_bottom_sheet.dart';

DateTime _clampDate(DateTime value, DateTime first, DateTime last) {
  final date = DateUtils.dateOnly(value);
  return date.isBefore(first)
      ? first
      : date.isAfter(last)
          ? last
          : date;
}

Future<DateTime?> showKnectDatePicker(BuildContext context,
    {required DateTime initial,
    required DateTime first,
    required DateTime last}) {
  final from = DateUtils.dateOnly(first), to = DateUtils.dateOnly(last);
  assert(!to.isBefore(from));
  return showKnectBottomSheet<DateTime>(context,
      title: 'Select date',
      child: Builder(
          builder: (sheetContext) => _DateSelection(
                first: from,
                last: to,
                initial: DateTimeRange(
                    start: _clampDate(initial, from, to),
                    end: _clampDate(initial, from, to)),
                range: false,
                onSubmit: (value) => Navigator.pop(sheetContext, value.start),
              )));
}

Future<DateTimeRange?> showKnectDateRangePicker(BuildContext context,
    {required DateTimeRange initial,
    required DateTime first,
    required DateTime last}) {
  final from = DateUtils.dateOnly(first), to = DateUtils.dateOnly(last);
  assert(!to.isBefore(from));
  return showKnectBottomSheet<DateTimeRange>(context,
      title: 'Select date range',
      child: Builder(
          builder: (sheetContext) => _DateSelection(
                first: from,
                last: to,
                initial: DateTimeRange(
                    start: _clampDate(initial.start, from, to),
                    end: _clampDate(initial.end, from, to)),
                range: true,
                onSubmit: (value) => Navigator.pop(sheetContext, value),
              )));
}

class _DateSelection extends StatefulWidget {
  const _DateSelection(
      {required this.initial,
      required this.first,
      required this.last,
      required this.range,
      required this.onSubmit});
  final DateTimeRange initial;
  final DateTime first, last;
  final bool range;
  final ValueChanged<DateTimeRange> onSubmit;
  @override
  State<_DateSelection> createState() => _DateSelectionState();
}

class _DateSelectionState extends State<_DateSelection> {
  late DateTime _start = widget.initial.start;
  DateTime? _end;
  late DateTime _month = DateTime(_start.year, _start.month);
  final _grid = GlobalKey();
  DateTime? _anchor;
  @override
  void initState() {
    super.initState();
    _end = widget.initial.end;
  }

  DateTimeRange get _selection {
    final end = _end ?? _start;
    return DateTimeRange(
        start: _start.isBefore(end) ? _start : end,
        end: _start.isBefore(end) ? end : _start);
  }

  bool _allowed(DateTime d) =>
      !d.isBefore(widget.first) && !d.isAfter(widget.last);
  bool _canMove(int delta) {
    final m = DateTime(_month.year, _month.month + delta);
    return !DateTime(m.year, m.month + 1, 0).isBefore(widget.first) &&
        !m.isAfter(widget.last);
  }

  void _move(int delta) {
    if (_canMove(delta)) {
      setState(() => _month = DateTime(_month.year, _month.month + delta));
    }
  }

  void _tap(DateTime date) => setState(() {
        if (!widget.range) {
          _start = date;
          _end = date;
        } else if (_end != null) {
          _start = date;
          _end = null;
        } else {
          _end = date;
        }
      });
  int get _offset =>
      (_month.weekday % 7 -
          MaterialLocalizations.of(context).firstDayOfWeekIndex +
          7) %
      7;
  DateTime? _at(Offset position) {
    final box = _grid.currentContext?.findRenderObject() as RenderBox?;
    if (box == null ||
        position.dx < 0 ||
        position.dy < 0 ||
        position.dx >= box.size.width ||
        position.dy >= box.size.height) {
      return null;
    }
    final column = (position.dx / (box.size.width / 7)).floor();
    final row = (position.dy / (box.size.height / 6)).floor();
    final day = row * 7 + column - _offset + 1;
    if (day < 1 || day > DateUtils.getDaysInMonth(_month.year, _month.month)) {
      return null;
    }
    final date = DateTime(_month.year, _month.month, day);
    return _allowed(date) ? date : null;
  }

  void _dragStart(DragStartDetails details) {
    final date = _at(details.localPosition);
    if (date == null) return;
    _anchor = date;
    setState(() {
      _start = date;
      _end = date;
    });
  }

  void _dragUpdate(DragUpdateDetails details) {
    final date = _at(details.localPosition);
    if (date != null && _anchor != null) setState(() => _end = date);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), local = MaterialLocalizations.of(context);
    final colors = theme.colorScheme, selection = _selection;
    final today = DateUtils.dateOnly(DateTime.now());
    final cellHeight = 48.0 * MediaQuery.textScalerOf(context).scale(14) / 14;
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.range) ...[
            Text(
                '${Clock.shortDate(selection.start)} ${selection.start.year} - ${Clock.shortDate(selection.end)} ${selection.end.year}',
                key: const Key('calendar.rangeLabel'),
                style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Text('Tap start and end dates, or drag across days.',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: colors.onSurfaceVariant)),
            const SizedBox(height: 12),
          ],
          GestureDetector(
              onHorizontalDragEnd: (d) {
                if ((d.primaryVelocity ?? 0).abs() > 100) {
                  _move(d.primaryVelocity! < 0 ? 1 : -1);
                }
              },
              child: Row(children: [
                IconButton(
                    tooltip: 'Previous month',
                    onPressed: _canMove(-1) ? () => _move(-1) : null,
                    icon: const Icon(Icons.chevron_left)),
                Expanded(
                    child: Text(local.formatMonthYear(_month),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium)),
                IconButton(
                    tooltip: 'Next month',
                    onPressed: _canMove(1) ? () => _move(1) : null,
                    icon: const Icon(Icons.chevron_right)),
              ])),
          Row(
              children: List.generate(
                  7,
                  (i) => Expanded(
                      child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                              local.narrowWeekdays[
                                  (i + local.firstDayOfWeekIndex) % 7],
                              textAlign: TextAlign.center,
                              style: theme.textTheme.labelMedium?.copyWith(
                                  color: colors.onSurfaceVariant)))))),
          GestureDetector(
            key: _grid,
            dragStartBehavior: DragStartBehavior.down,
            behavior: HitTestBehavior.opaque,
            onPanStart: widget.range ? _dragStart : null,
            onPanUpdate: widget.range ? _dragUpdate : null,
            onPanEnd: widget.range ? (_) => _anchor = null : null,
            onHorizontalDragEnd: widget.range
                ? null
                : (d) {
                    if ((d.primaryVelocity ?? 0).abs() > 100) {
                      _move(d.primaryVelocity! < 0 ? 1 : -1);
                    }
                  },
            child: Column(
                children: List.generate(
                    6,
                    (row) => SizedBox(
                        height: cellHeight,
                        child: Row(
                            children: List.generate(7, (col) {
                          final day = row * 7 + col - _offset + 1;
                          if (day < 1 ||
                              day >
                                  DateUtils.getDaysInMonth(
                                      _month.year, _month.month)) {
                            return const Expanded(child: SizedBox());
                          }
                          final date = DateTime(_month.year, _month.month, day),
                              allowed = _allowed(
                                  DateTime(_month.year, _month.month, day));
                          final endpoint =
                              DateUtils.isSameDay(date, selection.start) ||
                                  DateUtils.isSameDay(date, selection.end);
                          final inside = widget.range &&
                              !date.isBefore(selection.start) &&
                              !date.isAfter(selection.end);
                          final selected = widget.range
                              ? endpoint
                              : DateUtils.isSameDay(date, _start);
                          final id =
                              '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
                          return Expanded(
                              child: Semantics(
                                  label: local.formatFullDate(date),
                                  button: true,
                                  enabled: allowed,
                                  selected: selected,
                                  excludeSemantics: true,
                                  child: InkWell(
                                    key: ValueKey('calendar.day.$id'),
                                    onTap: allowed ? () => _tap(date) : null,
                                    child: Container(
                                        color: inside
                                            ? colors.primary
                                                .withValues(alpha: .1)
                                            : null,
                                        alignment: Alignment.center,
                                        child: Container(
                                          padding: const EdgeInsets.all(7),
                                          decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: selected
                                                  ? colors.primary
                                                  : null,
                                              border: !selected &&
                                                      DateUtils.isSameDay(
                                                          date, today)
                                                  ? Border.all(
                                                      color: colors.primary)
                                                  : null),
                                          child: Text('$day',
                                              style: theme.textTheme.bodyMedium
                                                  ?.copyWith(
                                                      color: !allowed
                                                          ? colors
                                                              .onSurfaceVariant
                                                              .withValues(
                                                                  alpha: .4)
                                                          : selected
                                                              ? colors.onPrimary
                                                              : colors
                                                                  .onSurface)),
                                        )),
                                  )));
                        }))))),
          ),
          const SizedBox(height: 8),
          TextButton(
              onPressed: _allowed(today)
                  ? () => setState(() {
                        _start = today;
                        _end = today;
                        _month = DateTime(today.year, today.month);
                      })
                  : null,
              child: const Text('Today')),
          const SizedBox(height: 8),
          FilledButton(
              onPressed: widget.range && _end == null
                  ? null
                  : () => widget.onSubmit(_selection),
              child: const Text('Submit')),
        ]);
  }
}
