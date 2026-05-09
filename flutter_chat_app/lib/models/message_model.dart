import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import '../core/constants/app_constants.dart';

/// Represents a single chat message.
///
/// WHY multiple message types: we use a [type] discriminator so we can
/// add new types (voice, file, etc.) without breaking existing documents.
class MessageModel extends Equatable {
  final String id;
  final String conversationId;
  final String senderId;
  final String senderName;
  final String? senderPhotoUrl;

  /// The raw content — text string, image URL, sticker ID, or system text.
  final String content;

  /// One of: text | image | sticker | system
  final String type;

  final DateTime createdAt;

  /// Map of uid → true for everyone who has seen the message.
  /// WHY map over list: O(1) lookup; marking read is a single field merge.
  final Map<String, bool> seenBy;

  /// Non-null when this message is a reply.
  final String? replyToMessageId;
  final String? replyToContent;

  /// Non-null when the message was deleted.
  final bool isDeleted;

  const MessageModel({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.senderName,
    this.senderPhotoUrl,
    required this.content,
    this.type = AppConstants.msgTypeText,
    required this.createdAt,
    this.seenBy = const {},
    this.replyToMessageId,
    this.replyToContent,
    this.isDeleted = false,
  });

  // ─── Factory: Firestore → Dart ────────────────────────────────
  factory MessageModel.fromMap(Map<String, dynamic> map, String id) {
    return MessageModel(
      id: id,
      conversationId: map['conversationId'] as String? ?? '',
      senderId: map['senderId'] as String? ?? '',
      senderName: map['senderName'] as String? ?? 'Unknown',
      senderPhotoUrl: map['senderPhotoUrl'] as String?,
      content: map['content'] as String? ?? '',
      type: map['type'] as String? ?? AppConstants.msgTypeText,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      seenBy: Map<String, bool>.from(map['seenBy'] as Map? ?? {}),
      replyToMessageId: map['replyToMessageId'] as String?,
      replyToContent: map['replyToContent'] as String?,
      isDeleted: map['isDeleted'] as bool? ?? false,
    );
  }

  factory MessageModel.fromDoc(DocumentSnapshot doc) {
    return MessageModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
  }

  // ─── Dart → Firestore ─────────────────────────────────────────
  Map<String, dynamic> toMap() {
    return {
      'conversationId': conversationId,
      'senderId': senderId,
      'senderName': senderName,
      'senderPhotoUrl': senderPhotoUrl,
      'content': content,
      'type': type,
      'createdAt': Timestamp.fromDate(createdAt),
      'seenBy': seenBy,
      'replyToMessageId': replyToMessageId,
      'replyToContent': replyToContent,
      'isDeleted': isDeleted,
    };
  }

  MessageModel copyWith({
    String? content,
    Map<String, bool>? seenBy,
    bool? isDeleted,
  }) {
    return MessageModel(
      id: id,
      conversationId: conversationId,
      senderId: senderId,
      senderName: senderName,
      senderPhotoUrl: senderPhotoUrl,
      content: content ?? this.content,
      type: type,
      createdAt: createdAt,
      seenBy: seenBy ?? this.seenBy,
      replyToMessageId: replyToMessageId,
      replyToContent: replyToContent,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  bool isSentBy(String uid) => senderId == uid;

  @override
  List<Object?> get props =>
      [id, senderId, content, type, createdAt, seenBy, isDeleted];
}
