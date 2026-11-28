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
