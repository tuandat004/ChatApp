import 'package:intl/intl.dart';

/// Extension methods on [DateTime] for human-readable formatting.
///
/// WHY extensions instead of static helpers?
/// → Cleaner call sites: `message.createdAt.timeOnly` reads like English.
extension ChatDateTimeExtension on DateTime {
  /// "10:35 AM"
  String get timeOnly => DateFormat('hh:mm a').format(this);

  /// "Mon, May 6"
  String get dayAndMonth => DateFormat('EEE, MMM d').format(this);

  /// "Today", "Yesterday", or "Mon, May 6"
  String get friendlyDay {
    final now = DateTime.now();
    if (_isSameDay(now)) return 'Today';
    if (_isSameDay(now.subtract(const Duration(days: 1)))) return 'Yesterday';
    return dayAndMonth;
  }

  /// Smart short format for conversation lists:
  /// - Same day → "10:35 AM"
  /// - This week → "Mon"
  /// - Older → "05/01"
  String get conversationPreviewTime {
    final now = DateTime.now();
    if (_isSameDay(now)) return timeOnly;
    if (isAfter(now.subtract(const Duration(days: 7)))) {
      return DateFormat('EEE').format(this);
    }
    return DateFormat('MM/dd').format(this);
  }

  bool _isSameDay(DateTime other) =>
      year == other.year && month == other.month && day == other.day;

  /// Returns true if [other] is from a different calendar day.
  bool isOnDifferentDayFrom(DateTime other) => !_isSameDay(other);
}
