import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../../core/constants/app_constants.dart';
import '../../core/constants/color_constants.dart';
import '../../core/utils/date_utils.dart';
import '../../models/conversation_model.dart';
import '../../models/message_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/user_provider.dart';
import '../../widgets/chat/message_bubble.dart';
import '../../widgets/chat/chat_input.dart';
import '../../widgets/chat/typing_indicator.dart';
import '../../widgets/common/user_avatar.dart';

/// The main 1-to-1 chat screen.
///
/// Architecture decisions:
/// • Messages are streamed in real time via messagesStreamProvider.
/// • Typing updates are debounced — we only write to Firestore after
///   500ms of inactivity to avoid hammering the database on every keystroke.
/// • The ListView is reversed (newest at bottom) — Flutter renders it
///   upside-down so we don't have to jump to the bottom manually.
class ChatScreen extends ConsumerStatefulWidget {
  final ConversationModel conversation;
  final UserModel otherUser;

  const ChatScreen({
    super.key,
    required this.conversation,
    required this.otherUser,
  });

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _scrollController = ScrollController();
  final _inputController = TextEditingController();
  final _imagePicker = ImagePicker();

  bool _isTyping = false;

  @override
  void initState() {
    super.initState();
    // Mark conversation as read when screen opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final uid = ref.read(currentUserProvider)?.uid;
      if (uid != null) {
        ref.read(chatNotifierProvider.notifier).markRead(
              conversationId: widget.conversation.id,
              uid: uid,
            );
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _inputController.dispose();
    _clearTyping();
    super.dispose();
  }

  // ─── Typing indicator ───────────────────────────────────────────
  void _onTextChanged(String text) {
    final me = ref.read(currentUserProvider);
    if (me == null) return;

    final nowTyping = text.isNotEmpty;
    if (nowTyping != _isTyping) {
      _isTyping = nowTyping;
      ref.read(chatNotifierProvider.notifier).setTyping(
            conversationId: widget.conversation.id,
            userId: me.uid,
            displayName: me.displayName,
            isTyping: _isTyping,
          );
    }
  }

  void _clearTyping() {
    final me = ref.read(currentUserProvider);
    if (me == null) return;
    ref.read(chatNotifierProvider.notifier).setTyping(
          conversationId: widget.conversation.id,
          userId: me.uid,
          displayName: me.displayName,
          isTyping: false,
        );
  }

  // ─── Send text ──────────────────────────────────────────────────
  Future<void> _sendText() async {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;
    _inputController.clear();
    _isTyping = false;
    _clearTyping();

    final me = ref.read(currentUserProvider);
    if (me == null) return;

    await ref.read(chatNotifierProvider.notifier).sendText(
          conversationId: widget.conversation.id,
          sender: me,
          text: text,
        );
  }

  // ─── Send image ─────────────────────────────────────────────────
  Future<void> _pickAndSendImage() async {
    final picked = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: AppConstants.imageQuality,
    );
    if (picked == null) return;

    final me = ref.read(currentUserProvider);
    if (me == null) return;

    await ref.read(chatNotifierProvider.notifier).sendImage(
          conversationId: widget.conversation.id,
          sender: me,
          imageFile: File(picked.path),
        );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(currentUserProvider);
    final messagesAsync =
        ref.watch(messagesStreamProvider(widget.conversation.id));
    final typingAsync =
        ref.watch(typingStreamProvider(widget.conversation.id));
    final otherUserLive =
        ref.watch(streamUserProvider(widget.otherUser.uid)).valueOrNull ??
            widget.otherUser;

    return Scaffold(
      backgroundColor: AppColors.scaffoldDark,
      appBar: _buildAppBar(context, otherUserLive),
      body: Column(
        children: [
          // ─── Messages list ──────────────────────────────────────
          Expanded(
            child: messagesAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
              error: (e, _) => Center(
                  child: Text('Error: $e',
                      style: const TextStyle(color: AppColors.error))),
              data: (messages) {
                if (messages.isEmpty) {
                  return _EmptyChatState(otherUser: widget.otherUser);
                }
                return ListView.builder(
                  controller: _scrollController,
                  reverse: true, // newest message at bottom
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  itemCount: messages.length,
                  itemBuilder: (context, i) {
                    final msg = messages[i];
                    final prevMsg = i < messages.length - 1
                        ? messages[i + 1]
                        : null;

                    // Date divider between messages from different days
                    final showDivider = prevMsg != null &&
                        ChatDateUtils.shouldShowDateDivider(
                            msg.createdAt, prevMsg.createdAt);

                    return Column(
                      children: [
                        if (showDivider)
                          _DateDivider(date: prevMsg.createdAt),
                        MessageBubble(
                          message: msg,
                          isSentByMe: msg.isSentBy(currentUser?.uid ?? ''),
                          onLongPress: () =>
                              _showMessageOptions(context, msg),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),

          // ─── Typing indicator ───────────────────────────────────
          typingAsync.when(
            data: (typers) => typers.isNotEmpty
                ? TypingIndicator(
                    typerName: typers.first.displayName)
                : const SizedBox.shrink(),
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),

          // ─── Input bar ──────────────────────────────────────────
          ChatInput(
            controller: _inputController,
            onTextChanged: _onTextChanged,
            onSendText: _sendText,
            onPickImage: _pickAndSendImage,
            onSendSticker: (stickerId) {
              final me = ref.read(currentUserProvider);
              if (me == null) return;
              ref.read(chatNotifierProvider.notifier).sendSticker(
                    conversationId: widget.conversation.id,
                    sender: me,
                    stickerId: stickerId,
                  );
            },
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
      BuildContext context, UserModel otherUser) {
    return AppBar(
      backgroundColor: AppColors.surfaceDark,
      leadingWidth: 40,
      titleSpacing: 0,
      title: Row(
        children: [
          UserAvatar(
            photoUrl: otherUser.photoUrl,
            name: otherUser.displayName,
            radius: 20,
            showOnline: true,
            isOnline: otherUser.isOnline,
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                otherUser.displayName,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600),
              ),
              Text(
                otherUser.isOnline ? 'Online' : 'Offline',
                style: TextStyle(
                  color: otherUser.isOnline
                      ? AppColors.online
                      : AppColors.textHint,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.videocam_outlined, color: Colors.white),
          onPressed: () {}, // Phase 2: video call
        ),
        IconButton(
          icon: const Icon(Icons.call_outlined, color: Colors.white),
          onPressed: () {}, // Phase 2: voice call
        ),
      ],
    );
  }

  void _showMessageOptions(BuildContext context, MessageModel msg) {
    final me = ref.read(currentUserProvider);
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.cardDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            if (msg.isSentBy(me?.uid ?? ''))
              ListTile(
                leading: const Icon(Icons.delete_outline,
                    color: AppColors.error),
                title: const Text('Delete Message',
                    style: TextStyle(color: AppColors.error)),
                onTap: () {
                  Navigator.pop(context);
                  ref.read(chatNotifierProvider.notifier).deleteMessage(
                        conversationId: widget.conversation.id,
                        messageId: msg.id,
                      );
                },
              ),
            ListTile(
              leading: const Icon(Icons.copy_outlined,
                  color: AppColors.textSecondary),
              title: const Text('Copy Text',
                  style: TextStyle(color: Colors.white)),
              onTap: () => Navigator.pop(context),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

// ─── Date Divider ─────────────────────────────────────────────────────────────
class _DateDivider extends StatelessWidget {
  final DateTime date;
  const _DateDivider({required this.date});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          const Expanded(child: Divider(color: AppColors.divider)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              ChatDateUtils.formatDay(date),
              style: const TextStyle(
                  color: AppColors.textHint, fontSize: 11),
            ),
          ),
          const Expanded(child: Divider(color: AppColors.divider)),
        ],
      ),
    );
  }
}

// ─── Empty State ──────────────────────────────────────────────────────────────
class _EmptyChatState extends StatelessWidget {
  final UserModel otherUser;
  const _EmptyChatState({required this.otherUser});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          UserAvatar(
              photoUrl: otherUser.photoUrl,
              name: otherUser.displayName,
              radius: 40),
          const SizedBox(height: 16),
          Text(
            otherUser.displayName,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Say hello! 👋',
            style: TextStyle(
                color: Colors.white.withValues(alpha: 0.4), fontSize: 14),
          ),
        ],
      ),
    );
  }
}
