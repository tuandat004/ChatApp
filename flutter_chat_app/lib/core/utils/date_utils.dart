import 'package:intl/intl.dart';

/// Date/time helpers used across the app.
class ChatDateUtils {
  ChatDateUtils._();

  /// e.g. "10:35 AM"
  static String formatTime(DateTime dt) => DateFormat('hh:mm a').format(dt);

  /// e.g. "Mon, May 6"
  static String formatDay(DateTime dt) => DateFormat('EEE, MMM d').format(dt);

  /// Smart format for conversation list:
  /// - today → "10:35 AM"
  /// - this week → "Mon"
  /// - older → "05/01"
  static String formatConversationTime(DateTime dt) {
    final now = DateTime.now();
    if (_isToday(dt, now)) return formatTime(dt);
    if (_isThisWeek(dt, now)) return DateFormat('EEE').format(dt);
    return DateFormat('MM/dd').format(dt);
  }

  /// Returns true when two messages are far enough apart to show a date divider.
  static bool shouldShowDateDivider(DateTime a, DateTime b) {
    return a.year != b.year || a.month != b.month || a.day != b.day;
  }

  static bool _isToday(DateTime dt, DateTime now) {
    return dt.year == now.year && dt.month == now.month && dt.day == now.day;
  }

  static bool _isThisWeek(DateTime dt, DateTime now) {
    final weekAgo = now.subtract(const Duration(days: 7));
    return dt.isAfter(weekAgo);
  }
}
