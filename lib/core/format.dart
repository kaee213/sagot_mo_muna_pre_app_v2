import 'package:intl/intl.dart';

class AppFormat {
  static final NumberFormat peso = NumberFormat.currency(
    symbol: '₱',
    locale: 'en_PH',
    decimalDigits: 2,
  );

  static final DateFormat date = DateFormat('d MMM yyyy');
  static final DateFormat shortDate = DateFormat('d MMM');
  static final DateFormat dateTime = DateFormat('d MMM yyyy, h:mm a');

  static String money(double value) => peso.format(value);

  static String dateString(DateTime value) => date.format(value);

  static String dateTimeString(DateTime value) => dateTime.format(value);

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  static String relativeDate(DateTime value) {
    final now = DateTime.now();
    final diff = now.difference(value);
    if (diff.inDays == 0) return 'Today';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays > 1 && diff.inDays < 7) return '${diff.inDays} days ago';
    return dateString(value);
  }

  static String overdueLabel(DateTime dueDate) {
    final days = DateTime.now().difference(dueDate).inDays;
    if (days <= 0) return 'Due today';
    if (days == 1) return 'Overdue by 1 day';
    return 'Overdue by $days days';
  }
}
