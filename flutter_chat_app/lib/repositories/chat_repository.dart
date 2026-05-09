import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants/app_constants.dart';
import '../models/conversation_model.dart';
import '../models/message_model.dart';
import '../models/typing_model.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';

/// Chat repository — owns all messaging business logic.
class ChatRepository {
  final FirestoreService _firestoreService;

  ChatRepository({required FirestoreService firestoreService})
      : _firestoreService = firestoreService;

  // ─── Conversations ────────────────────────────────────────────

  Stream<List<ConversationModel>> streamConversations(String uid) =>
      _firestoreService.streamConversations(uid);

  Future<ConversationModel> getOrCreateConversation({
    required UserModel me,
    required UserModel other,
  }) =>
      _firestoreService.getOrCreateConversation(me: me, other: other);

  // ─── Messages ─────────────────────────────────────────────────

  Stream<List<MessageModel>> streamMessages(String conversationId) =>
      _firestoreService.streamMessages(conversationId: conversationId);

  Future<List<MessageModel>> loadMoreMessages({
    required String conversationId,
    required DocumentSnapshot lastDoc,
  }) =>
      _firestoreService.loadMoreMessages(
        conversationId: conversationId,
        lastDoc: lastDoc,
      );

  /// Build and send a text message.
  Future<void> sendTextMessage({
    required String conversationId,
    required UserModel sender,
    required String text,
    String? replyToMessageId,
    String? replyToContent,
  }) async {
    final msg = MessageModel(
      id: '',
      conversationId: conversationId,
      senderId: sender.uid,
      senderName: sender.displayName,
      senderPhotoUrl: sender.photoUrl,
      content: text,
      type: AppConstants.msgTypeText,
      createdAt: DateTime.now(),
      replyToMessageId: replyToMessageId,
      replyToContent: replyToContent,
    );
    await _firestoreService.sendMessage(
      message: msg,
      lastMsgPreview: text.length > 40 ? '${text.substring(0, 40)}…' : text,
    );
  }

  /// Build and send an image message.
  Future<void> sendImageMessage({
    required String conversationId,
    required UserModel sender,
    required String imageUrl,
  }) async {
    final msg = MessageModel(
      id: '',
      conversationId: conversationId,
      senderId: sender.uid,
      senderName: sender.displayName,
      senderPhotoUrl: sender.photoUrl,
      content: imageUrl,
      type: AppConstants.msgTypeImage,
      createdAt: DateTime.now(),
    );
    await _firestoreService.sendMessage(
      message: msg,
      lastMsgPreview: '📷 Photo',
    );
  }

  /// Build and send a sticker message.
  Future<void> sendStickerMessage({
    required String conversationId,
    required UserModel sender,
    required String stickerId,
  }) async {
    final msg = MessageModel(
      id: '',
      conversationId: conversationId,
      senderId: sender.uid,
      senderName: sender.displayName,
      senderPhotoUrl: sender.photoUrl,
      content: stickerId,
      type: AppConstants.msgTypeSticker,
      createdAt: DateTime.now(),
    );
    await _firestoreService.sendMessage(
      message: msg,
      lastMsgPreview: '🎉 Sticker',
    );
  }

  Future<void> markRead({
    required String conversationId,
    required String uid,
  }) =>
      _firestoreService.markConversationRead(
          conversationId: conversationId, uid: uid);

  Future<void> deleteMessage({
    required String conversationId,
    required String messageId,
  }) =>
      _firestoreService.deleteMessage(
          conversationId: conversationId, messageId: messageId);

  // ─── Typing ───────────────────────────────────────────────────

  Future<void> setTyping({
    required String conversationId,
    required String userId,
    required String displayName,
    required bool isTyping,
  }) =>
      _firestoreService.setTyping(
        conversationId: conversationId,
        userId: userId,
        displayName: displayName,
        isTyping: isTyping,
      );

  Stream<List<TypingModel>> streamTyping({
    required String conversationId,
    required String currentUid,
  }) =>
      _firestoreService.streamTyping(
        conversationId: conversationId,
        currentUid: currentUid,
      );
}
