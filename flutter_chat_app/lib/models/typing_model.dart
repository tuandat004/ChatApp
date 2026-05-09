import 'package:cloud_firestore/cloud_firestore.dart';

/// Tracks who is currently typing in a conversation.
/// Stored in: conversations/{conversationId}/typing/{userId}
///
/// WHY a sub-collection (not a field on the conversation)?
/// → Typing updates are extremely frequent. Isolating them means
///   the main conversation document (and its listeners) are not hammered
///   by every keystroke — Firestore charges per document read.
class TypingModel {
  final String userId;
  final String displayName;
  final bool isTyping;
  final DateTime updatedAt;

  const TypingModel({
    required this.userId,
    required this.displayName,
    required this.isTyping,
    required this.updatedAt,
  });

  factory TypingModel.fromMap(Map<String, dynamic> map, String userId) {
    return TypingModel(
      userId: userId,
      displayName: map['displayName'] as String? ?? 'User',
      isTyping: map['isTyping'] as bool? ?? false,
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'displayName': displayName,
      'isTyping': isTyping,
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}
