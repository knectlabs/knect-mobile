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
    title: 'Choose date',
    child: Builder(
      builder: (sheetContext) => SizedBox(
        height: 320,
        child: CalendarDatePicker(
          initialDate: initialDate.isBefore(firstDate)
              ? firstDate
              : initialDate.isAfter(lastDate)
                  ? lastDate
                  : initialDate,
          firstDate: firstDate,
          lastDate: lastDate,
          onDateChanged: (date) => Navigator.of(sheetContext).pop(date),
        ),
      ),
    ),
  );
}
