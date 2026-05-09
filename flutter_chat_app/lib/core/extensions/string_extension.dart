/// Extension methods on [String] for common chat-app transformations.
extension ChatStringExtension on String {
  /// Capitalize only the first letter; leave the rest unchanged.
  /// "hello world" → "Hello world"
  String get capitalizeFirst {
    if (isEmpty) return this;
    return this[0].toUpperCase() + substring(1);
  }

  /// Returns initials from a display name (up to 2 characters).
  /// "Alice Smith" → "AS", "Bob" → "B"
  String get initials {
    final parts = trim().split(RegExp(r'\s+'));
    return parts
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
  }

  /// Truncates to [maxLen] characters and adds an ellipsis.
  String truncate(int maxLen) {
    if (length <= maxLen) return this;
    return '${substring(0, maxLen)}…';
  }

  /// Returns true if the string is a valid email address.
  bool get isValidEmail {
    final regex = RegExp(r'^[\w\-\.]+@([\w\-]+\.)+[\w\-]{2,}$');
    return regex.hasMatch(trim());
  }

  /// Converts to lowercase for Firestore search index.
  String get searchKey => toLowerCase().trim();
}
