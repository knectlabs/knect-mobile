import 'package:flutter/material.dart';

import 'knect_bottom_sheet.dart';

Future<DateTime?> showKnectDatePicker(
  BuildContext context, {
  required DateTime initial,
  required DateTime first,
  required DateTime last,
}) {
  final firstDate = DateUtils.dateOnly(first);
  final lastDate = DateUtils.dateOnly(last);
  final initialDate = DateUtils.dateOnly(initial);
  assert(!lastDate.isBefore(firstDate));
  return showKnectBottomSheet<DateTime>(
    context,
    title: 'Select date',
    contentPadding: const EdgeInsets.only(bottom: 16),
    child: _DateSelection(
      initial: initialDate.isBefore(firstDate)
          ? firstDate
          : initialDate.isAfter(lastDate)
              ? lastDate
              : initialDate,
      first: firstDate,
      last: lastDate,
    ),
  );
}

class _DateSelection extends StatefulWidget {
  const _DateSelection(
      {required this.initial, required this.first, required this.last});
  final DateTime initial;
  final DateTime first;
  final DateTime last;

  @override
  State<_DateSelection> createState() => _DateSelectionState();
}

class _DateSelectionState extends State<_DateSelection> {
  late DateTime _selected = widget.initial;
  int _revision = 0;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final todayAllowed =
        !today.isBefore(widget.first) && !today.isAfter(widget.last);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
          height: 320,
          child: CalendarDatePicker(
            key: ValueKey(_revision),
            initialDate: _selected,
            firstDate: widget.first,
            lastDate: widget.last,
            onDateChanged: (date) => setState(() => _selected = date),
          )),
      TextButton(
          onPressed: todayAllowed
              ? () => setState(() {
                    _selected = today;
                    _revision++;
                  })
              : null,
          child: const Text('Today')),
      const SizedBox(height: 8),
      Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(_selected),
                child: const Text('Submit'),
              ))),
    ]);
  }
}

Future<DateTime?> showKnectMonthPicker(BuildContext context,
        {required DateTime initial,
        required DateTime first,
        required DateTime last}) =>
    showKnectBottomSheet<DateTime>(context,
        title: 'Select period',
        child: _MonthSelection(initial: initial, first: first, last: last));

class _MonthSelection extends StatefulWidget {
  const _MonthSelection(
      {required this.initial, required this.first, required this.last});
  final DateTime initial, first, last;
  @override
  State<_MonthSelection> createState() => _MonthSelectionState();
}

class _MonthSelectionState extends State<_MonthSelection> {
  late int _year = widget.initial.year;
  late DateTime _selected = DateTime(widget.initial.year, widget.initial.month);
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), local = MaterialLocalizations.of(context);
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            IconButton(
                tooltip: 'Previous year',
                onPressed: _year > widget.first.year
                    ? () => setState(() => _year--)
                    : null,
                icon: const Icon(Icons.chevron_left)),
            Expanded(
                child: Text('$_year',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium)),
            IconButton(
                tooltip: 'Next year',
                onPressed: _year < widget.last.year
                    ? () => setState(() => _year++)
                    : null,
                icon: const Icon(Icons.chevron_right))
          ]),
          const SizedBox(height: 16),
          GridView.count(
              crossAxisCount: 3,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              mainAxisExtent: 56,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: List.generate(12, (index) {
                final date = DateTime(_year, index + 1),
                    selected =
                        _selected.year == _year && _selected.month == index + 1;
                final allowed = !date.isBefore(
                        DateTime(widget.first.year, widget.first.month)) &&
                    !date
                        .isAfter(DateTime(widget.last.year, widget.last.month));
                return OutlinedButton(
                    key: ValueKey('calendar.month.$_year-${index + 1}'),
                    onPressed:
                        allowed ? () => setState(() => _selected = date) : null,
                    style: OutlinedButton.styleFrom(
                        backgroundColor:
                            selected ? theme.colorScheme.primary : null,
                        foregroundColor:
                            selected ? theme.colorScheme.onPrimary : null,
                        padding: const EdgeInsets.symmetric(horizontal: 4)),
                    child: Text(local
                        .formatMonthYear(date)
                        .replaceAll('$_year', '')
                        .trim()));
              })),
          const SizedBox(height: 24),
          FilledButton(
              onPressed: () => Navigator.pop(context, _selected),
              child: const Text('Submit')),
        ]);
  }
}
