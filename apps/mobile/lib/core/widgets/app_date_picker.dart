import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../constants/app_spacing.dart';

/// Keep Material's calendar, year switch and manual entry. At large text
/// the standard desktop heading wraps inside the fixed-height date header.
Future<DateTime?> showAppDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  DateTime? currentDate,
  String? helpText,
}) => showDialog<DateTime>(
  context: context,
  builder: (context) {
    final text = Theme.of(context).textTheme;
    final size = MediaQuery.sizeOf(context);
    final scale = MediaQuery.textScalerOf(context);
    // Material switches to a two-line headline above 70 logical pixels.
    final large = scale.scale(text.headlineLarge!.fontSize!) > 70;
    final scaledUp = scale.scale(text.bodyLarge!.fontSize!) > 20;
    final compact = size.width < 440 && scaledUp;
    final short = size.height < 440;
    final landscape = size.width > size.height;
    // At 320 logical pixels, the circular fill leaves only 30 for a day
    // label. Use Material's small label size to leave room for both digits.
    final dayStyle = compact && size.width < 340
        ? text.labelSmall!.copyWith(fontSize: 11)
        : compact || (short && scaledUp)
        ? text.labelSmall
        : null;
    final picker = DatePickerTheme.of(context);
    // A prior value can lie outside today's editable range. Bound only
    // the initial calendar view. Cancel must leave the saved date intact.
    final day = DateUtils.dateOnly(initialDate);
    final first = DateUtils.dateOnly(firstDate);
    final last = DateUtils.dateOnly(lastDate);
    final initial = day.isBefore(first)
        ? first
        : day.isAfter(last)
        ? last
        : day;
    return DatePickerTheme(
      data: picker.copyWith(
        headerHeadlineStyle: large || compact || landscape
            ? text.headlineSmall
            : null,
        toggleButtonTextStyle: compact ? text.labelMedium : null,
        dayStyle: dayStyle,
        weekdayStyle: compact ? text.labelMedium : null,
      ),
      child: DatePickerDialog(
        initialDate: initial,
        firstDate: first,
        lastDate: last,
        currentDate: currentDate,
        helpText: helpText,
        insetPadding: EdgeInsets.symmetric(
          horizontal: compact ? AppSpacing.xs : AppSpacing.md,
          vertical: short ? AppSpacing.sm : AppSpacing.lg,
        ),
        calendarDelegate: compact
            ? const _CompactCalendar()
            : const GregorianCalendarDelegate(),
      ),
    );
  },
);

class _CompactCalendar extends GregorianCalendarDelegate {
  const _CompactCalendar();

  @override
  String formatMonthYear(DateTime date, MaterialLocalizations localizations) =>
      DateFormat.yMMM().format(date);
}
