import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/conversation_model.dart';
import '../models/message_model.dart';
import '../models/typing_model.dart';
import '../models/user_model.dart';
import '../repositories/chat_repository.dart';
import '../repositories/storage_repository.dart';
import 'auth_provider.dart';
import 'user_provider.dart';

// ─── Repository ───────────────────────────────────────────────────────────────
final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return ChatRepository(
      firestoreService: ref.watch(firestoreServiceProvider));
});

// ─── Conversations Stream ─────────────────────────────────────────────────────
final conversationsStreamProvider =
    StreamProvider<List<ConversationModel>>((ref) {
  final uid = ref.watch(currentUserProvider.select((u) => u?.uid));
  if (uid == null) return const Stream.empty();
  return ref.watch(chatRepositoryProvider).streamConversations(uid);
});

// ─── Messages Stream for a conversation ──────────────────────────────────────
final messagesStreamProvider =
    StreamProvider.family<List<MessageModel>, String>(
        (ref, conversationId) {
  return ref
      .watch(chatRepositoryProvider)
      .streamMessages(conversationId);
});

// ─── Typing Stream ────────────────────────────────────────────────────────────
final typingStreamProvider =
    StreamProvider.family<List<TypingModel>, String>(
        (ref, conversationId) {
  final uid = ref.watch(currentUserProvider.select((u) => u?.uid ?? ''));
  return ref.watch(chatRepositoryProvider).streamTyping(
        conversationId: conversationId,
        currentUid: uid,
      );
});

// ─── Chat Actions Notifier ────────────────────────────────────────────────────
/// Central notifier for all chat actions (send, delete, typing, image upload).
class ChatNotifier extends StateNotifier<AsyncValue<void>> {
  final ChatRepository _chatRepo;
  final StorageRepository _storageRepo;

  ChatNotifier(this._chatRepo, this._storageRepo)
      : super(const AsyncData(null));

  // ─── Get / Create conversation ───────────────────────────────
  Future<ConversationModel> getOrCreateConversation({
    required UserModel me,
    required UserModel other,
  }) {
    return _chatRepo.getOrCreateConversation(me: me, other: other);
  }

  // ─── Send text ───────────────────────────────────────────────
  Future<void> sendText({
    required String conversationId,
    required UserModel sender,
    required String text,
    String? replyToMessageId,
    String? replyToContent,
  }) async {
    await _chatRepo.sendTextMessage(
      conversationId: conversationId,
      sender: sender,
      text: text,
      replyToMessageId: replyToMessageId,
      replyToContent: replyToContent,
    );
  }

  // ─── Send image ──────────────────────────────────────────────
  Future<void> sendImage({
    required String conversationId,
    required UserModel sender,
    required File imageFile,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final url = await _storageRepo.uploadChatImage(
        file: imageFile,
        conversationId: conversationId,
      );
      await _chatRepo.sendImageMessage(
        conversationId: conversationId,
        sender: sender,
        imageUrl: url,
      );
    });
  }

  // ─── Send sticker ────────────────────────────────────────────
  Future<void> sendSticker({
    required String conversationId,
    required UserModel sender,
    required String stickerId,
  }) async {
    await _chatRepo.sendStickerMessage(
      conversationId: conversationId,
      sender: sender,
      stickerId: stickerId,
    );
  }

  // ─── Typing indicator ────────────────────────────────────────
  Future<void> setTyping({
    required String conversationId,
    required String userId,
    required String displayName,
    required bool isTyping,
  }) async {
    await _chatRepo.setTyping(
      conversationId: conversationId,
      userId: userId,
      displayName: displayName,
      isTyping: isTyping,
    );
  }

  // ─── Mark read ───────────────────────────────────────────────
  Future<void> markRead(
          {required String conversationId, required String uid}) =>
      _chatRepo.markRead(conversationId: conversationId, uid: uid);

  // ─── Delete message ──────────────────────────────────────────
  Future<void> deleteMessage({
    required String conversationId,
    required String messageId,
  }) async {
    await _chatRepo.deleteMessage(
      conversationId: conversationId,
      messageId: messageId,
    );
  }
}

final chatNotifierProvider =
    StateNotifierProvider<ChatNotifier, AsyncValue<void>>((ref) {
  return ChatNotifier(
    ref.watch(chatRepositoryProvider),
    ref.watch(storageRepositoryProvider),
  );
});
