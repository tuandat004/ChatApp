import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants/app_constants.dart';
import '../models/conversation_model.dart';
import '../models/message_model.dart';
import '../models/typing_model.dart';
import '../models/user_model.dart';

/// Direct Firestore I/O layer — no business logic, only reads/writes.
///
/// WHY this layer exists:
/// → Keeps Firestore API calls in one file → easy to swap to a different
///   backend later without touching repositories or UI.
/// → All query optimisations (indexes, limits, field masks) live here.
class FirestoreService {
  final FirebaseFirestore _db;

  FirestoreService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  // ─── Shortcuts ────────────────────────────────────────────────
  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection(AppConstants.usersCollection);

  CollectionReference<Map<String, dynamic>> get _conversations =>
      _db.collection(AppConstants.conversationsCollection);

  DocumentReference<Map<String, dynamic>> _conversation(String id) =>
      _conversations.doc(id);

  CollectionReference<Map<String, dynamic>> _messages(String convId) =>
      _conversation(convId)
          .collection(AppConstants.messagesSubcollection);

  CollectionReference<Map<String, dynamic>> _typing(String convId) =>
      _conversation(convId)
          .collection(AppConstants.typingSubcollection);

  // ═══════════════════════════════════════════════════════════════
  // USERS
  // ═══════════════════════════════════════════════════════════════

  /// Create or overwrite a user document (used on first login).
  Future<void> setUser(UserModel user) async {
    await _users.doc(user.uid).set(user.toMap(), SetOptions(merge: true));
  }

  /// Fetch a single user document once.
  Future<UserModel?> getUser(String uid) async {
    final snap = await _users.doc(uid).get();
    if (!snap.exists) return null;
    return UserModel.fromDoc(snap);
  }

  /// Stream real-time updates for a single user (used for presence).
  Stream<UserModel?> streamUser(String uid) {
    return _users.doc(uid).snapshots().map((snap) {
      if (!snap.exists) return null;
      return UserModel.fromDoc(snap);
    });
  }

  /// Update specific fields on a user document.
  Future<void> updateUser(String uid, Map<String, dynamic> data) async {
    await _users.doc(uid).update(data);
  }

  /// Search users by displayName prefix (case-sensitive).
  /// WHY: Firestore doesn't support full-text search. The common workaround
  /// is to store a lowercase copy and query with >= / <= range trick.
  Future<List<UserModel>> searchUsers({
    required String query,
    required String currentUid,
    int limit = AppConstants.usersPageSize,
  }) async {
    final lower = query.toLowerCase();
    final snap = await _users
        .where('displayNameLower',
            isGreaterThanOrEqualTo: lower,
            isLessThan: '${lower}z') // trick: \uf8ff is the highest BMP char
        .where(FieldPath.documentId, isNotEqualTo: currentUid)
        .limit(limit)
        .get();
    return snap.docs.map(UserModel.fromDoc).toList();
  }

  // ═══════════════════════════════════════════════════════════════
  // PRESENCE
  // ═══════════════════════════════════════════════════════════════

  Future<void> setOnline(String uid) async {
    await _users.doc(uid).update({
      'isOnline': true,
      'lastSeen': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setOffline(String uid) async {
    await _users.doc(uid).update({
      'isOnline': false,
      'lastSeen': FieldValue.serverTimestamp(),
    });
  }

  // ═══════════════════════════════════════════════════════════════
  // CONVERSATIONS
  // ═══════════════════════════════════════════════════════════════

  /// Stream all conversations for [uid] ordered by newest first.
  /// WHY arrayContains: participantIds is an array — this is the recommended
  /// Firestore pattern for "get all chats I'm in".
  Stream<List<ConversationModel>> streamConversations(String uid) {
    return _conversations
        .where('participantIds', arrayContains: uid)
        .orderBy('lastMessageAt', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map(ConversationModel.fromDoc).toList());
  }

  /// Get or create a conversation between two users.
  Future<ConversationModel> getOrCreateConversation({
    required UserModel me,
    required UserModel other,
  }) async {
    final convId = ConversationModel.generateId(me.uid, other.uid);
    final ref = _conversation(convId);
    final snap = await ref.get();

    if (snap.exists) {
      return ConversationModel.fromDoc(snap);
    }

    final conv = ConversationModel(
      id: convId,
      participantIds: [me.uid, other.uid]..sort(),
      participantNames: {me.uid: me.displayName, other.uid: other.displayName},
      participantPhotos: {me.uid: me.photoUrl, other.uid: other.photoUrl},
      lastMessageAt: DateTime.now(),
      createdAt: DateTime.now(),
    );
    await ref.set(conv.toMap());
    return conv;
  }

  // ═══════════════════════════════════════════════════════════════
  // MESSAGES
  // ═══════════════════════════════════════════════════════════════

  /// Real-time stream of the latest [limit] messages in a conversation.
  /// WHY limit: we show only the most recent 20; older ones loaded on scroll.
  Stream<List<MessageModel>> streamMessages({
    required String conversationId,
    int limit = AppConstants.messagesPageSize,
  }) {
    return _messages(conversationId)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) =>
            snap.docs.map(MessageModel.fromDoc).toList());
  }

  /// Load a page of older messages (pagination).
  Future<List<MessageModel>> loadMoreMessages({
    required String conversationId,
    required DocumentSnapshot lastDoc,
    int limit = AppConstants.messagesPageSize,
  }) async {
    final snap = await _messages(conversationId)
        .orderBy('createdAt', descending: true)
        .startAfterDocument(lastDoc)
        .limit(limit)
        .get();
    return snap.docs.map(MessageModel.fromDoc).toList();
  }

  /// Send a message + update conversation metadata in a batch.
  /// WHY batch write: both ops succeed or both fail — no orphaned messages.
  Future<void> sendMessage({
    required MessageModel message,
    required String lastMsgPreview,
  }) async {
    final batch = _db.batch();

    // 1. Add the message document
    final msgRef = _messages(message.conversationId).doc();
    batch.set(msgRef, message.toMap());

    // 2. Update the conversation's last-message metadata
    final convRef = _conversation(message.conversationId);
    batch.update(convRef, {
      'lastMessage': lastMsgPreview,
      'lastMessageType': message.type,
      'lastMessageSenderId': message.senderId,
      'lastMessageAt': FieldValue.serverTimestamp(),
      // Mark everyone else as unread
      'unreadBy.${message.senderId}': false,
    });

    await batch.commit();
  }

  /// Mark all messages sent by others as seen for [uid].
  Future<void> markConversationRead({
    required String conversationId,
    required String uid,
  }) async {
    await _conversation(conversationId).update({'unreadBy.$uid': false});
  }

  /// Soft-delete a message (keeps the document, hides content).
  Future<void> deleteMessage({
    required String conversationId,
    required String messageId,
  }) async {
    await _messages(conversationId)
        .doc(messageId)
        .update({'isDeleted': true, 'content': '🚫 Message deleted'});
  }

  // ═══════════════════════════════════════════════════════════════
  // TYPING INDICATOR
  // ═══════════════════════════════════════════════════════════════

  Future<void> setTyping({
    required String conversationId,
    required String userId,
    required String displayName,
    required bool isTyping,
  }) async {
    await _typing(conversationId).doc(userId).set(TypingModel(
          userId: userId,
          displayName: displayName,
          isTyping: isTyping,
          updatedAt: DateTime.now(),
        ).toMap());
  }

  /// Stream of all typing documents excluding the current user.
  Stream<List<TypingModel>> streamTyping({
    required String conversationId,
    required String currentUid,
  }) {
    return _typing(conversationId)
        .where('isTyping', isEqualTo: true)
        .snapshots()
        .map((snap) => snap.docs
            .where((d) => d.id != currentUid)
            .map((d) => TypingModel.fromMap(d.data(), d.id))
            .toList());
  }
}
