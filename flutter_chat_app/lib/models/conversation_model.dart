import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

/// A Conversation is the "chat room" document that sits between two users.
///
/// WHY keep a top-level conversations collection (not a sub-collection)?
/// → We can query "all conversations for user X" with a single where() call.
/// → Messages live in conversations/{id}/messages — collocated for cheap reads.
class ConversationModel extends Equatable {
  final String id;

  /// Both participant UIDs — always sorted alphabetically so the same pair
  /// always produces the same conversationId.
  final List<String> participantIds;

  /// Cached display data so the home screen never has to load the full user.
  final Map<String, String> participantNames;   // uid → displayName
  final Map<String, String?> participantPhotos; // uid → photoUrl

  final String lastMessage;
  final String lastMessageType;    // text | image | sticker
  final String lastMessageSenderId;
  final DateTime lastMessageAt;

  /// uid → true for participants who have NOT seen the last message.
  final Map<String, bool> unreadBy;

  final DateTime createdAt;

  const ConversationModel({
    required this.id,
    required this.participantIds,
    this.participantNames = const {},
    this.participantPhotos = const {},
    this.lastMessage = '',
    this.lastMessageType = 'text',
    this.lastMessageSenderId = '',
    required this.lastMessageAt,
    this.unreadBy = const {},
    required this.createdAt,
  });

  // ─── Factory: Firestore → Dart ────────────────────────────────
  factory ConversationModel.fromMap(Map<String, dynamic> map, String id) {
    return ConversationModel(
      id: id,
      participantIds: List<String>.from(map['participantIds'] as List? ?? []),
      participantNames:
          Map<String, String>.from(map['participantNames'] as Map? ?? {}),
      participantPhotos:
          Map<String, String?>.from(map['participantPhotos'] as Map? ?? {}),
      lastMessage: map['lastMessage'] as String? ?? '',
      lastMessageType: map['lastMessageType'] as String? ?? 'text',
      lastMessageSenderId: map['lastMessageSenderId'] as String? ?? '',
      lastMessageAt:
          (map['lastMessageAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      unreadBy: Map<String, bool>.from(map['unreadBy'] as Map? ?? {}),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  factory ConversationModel.fromDoc(DocumentSnapshot doc) {
    return ConversationModel.fromMap(
        doc.data() as Map<String, dynamic>, doc.id);
  }

  // ─── Dart → Firestore ─────────────────────────────────────────
  Map<String, dynamic> toMap() {
    return {
      'participantIds': participantIds,
      'participantNames': participantNames,
      'participantPhotos': participantPhotos,
      'lastMessage': lastMessage,
      'lastMessageType': lastMessageType,
      'lastMessageSenderId': lastMessageSenderId,
      'lastMessageAt': Timestamp.fromDate(lastMessageAt),
      'unreadBy': unreadBy,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Returns the OTHER participant's UID given the current user's UID.
  String otherUserId(String myUid) =>
      participantIds.firstWhere((id) => id != myUid, orElse: () => '');

  String otherUserName(String myUid) =>
      participantNames[otherUserId(myUid)] ?? 'User';

  String? otherUserPhoto(String myUid) =>
      participantPhotos[otherUserId(myUid)];

  bool hasUnread(String uid) => unreadBy[uid] == true;

  ConversationModel copyWith({
    String? lastMessage,
    String? lastMessageType,
    String? lastMessageSenderId,
    DateTime? lastMessageAt,
    Map<String, bool>? unreadBy,
  }) {
    return ConversationModel(
      id: id,
      participantIds: participantIds,
      participantNames: participantNames,
      participantPhotos: participantPhotos,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageType: lastMessageType ?? this.lastMessageType,
      lastMessageSenderId: lastMessageSenderId ?? this.lastMessageSenderId,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      unreadBy: unreadBy ?? this.unreadBy,
      createdAt: createdAt,
    );
  }

  /// Deterministic ID: sort both UIDs alphabetically and join with '_'.
  /// WHY: the same two users always generate the same conversationId — no
  ///      duplicates, no extra lookup needed.
  static String generateId(String uid1, String uid2) {
    final sorted = [uid1, uid2]..sort();
    return '${sorted[0]}_${sorted[1]}';
  }

  @override
  List<Object?> get props =>
      [id, participantIds, lastMessage, lastMessageAt, unreadBy];
}
