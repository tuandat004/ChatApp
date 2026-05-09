import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/color_constants.dart';
import '../../core/constants/route_constants.dart';
import '../../core/utils/date_utils.dart';
import '../../models/conversation_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../widgets/common/user_avatar.dart';
import '../../providers/user_provider.dart';

/// Home screen — shows the user's conversation list.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(currentUserProvider);
    final conversationsAsync = ref.watch(conversationsStreamProvider);

    return Scaffold(
      backgroundColor: AppColors.scaffoldDark,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceDark,
        title: const Text('Messages',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22)),
        actions: [
          IconButton(
            onPressed: () => context.push(AppRoutes.search),
            icon: const Icon(Icons.search_rounded, color: Colors.white),
          ),
          IconButton(
            onPressed: () => context.push(AppRoutes.profile),
            icon: UserAvatar(
              photoUrl: currentUser?.photoUrl,
              name: currentUser?.displayName ?? 'U',
              radius: 18,
              showOnline: true,
              isOnline: true,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: conversationsAsync.when(
        loading: () => const _ConversationsSkeleton(),
        error: (e, _) => Center(
          child: Text('Error: $e',
              style: const TextStyle(color: AppColors.error)),
        ),
        data: (conversations) {
          if (conversations.isEmpty) {
            return _EmptyConversations(
                onSearch: () => context.push(AppRoutes.search));
          }
          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: conversations.length,
            separatorBuilder: (_, __) =>
                const Divider(indent: 80, height: 1, color: AppColors.divider),
            itemBuilder: (context, i) {
              final conv = conversations[i];
              final myUid = currentUser?.uid ?? '';
              return _ConversationTile(
                conversation: conv,
                myUid: myUid,
                ref: ref,
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push(AppRoutes.search),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.edit_rounded, color: Colors.white),
      ),
    );
  }
}

// ─── Conversation Tile ────────────────────────────────────────────────────────
class _ConversationTile extends ConsumerWidget {
  final ConversationModel conversation;
  final String myUid;
  final WidgetRef ref;

  const _ConversationTile({
    required this.conversation,
    required this.myUid,
    required this.ref,
  });

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) {
    final otherUid = conversation.otherUserId(myUid);
    final otherUserAsync = widgetRef.watch(streamUserProvider(otherUid));
    final otherUser = otherUserAsync.valueOrNull;

    final hasUnread = conversation.hasUnread(myUid);
    final lastMsgTime =
        ChatDateUtils.formatConversationTime(conversation.lastMessageAt);

    return InkWell(
      onTap: () async {
        if (otherUser == null) return;
        final currentUserModel = widgetRef.read(currentUserProvider);
        if (currentUserModel == null) return;

        context.push(AppRoutes.chat, extra: {
          'conversation': conversation,
          'otherUser': otherUser,
        });
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            // Avatar with online dot
            UserAvatar(
              photoUrl: conversation.otherUserPhoto(myUid),
              name: conversation.otherUserName(myUid),
              radius: 26,
              showOnline: true,
              isOnline: otherUser?.isOnline ?? false,
            ),
            const SizedBox(width: 14),

            // Name + last message
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    conversation.otherUserName(myUid),
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight:
                          hasUnread ? FontWeight.bold : FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _buildLastMessagePreview(conversation),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: hasUnread
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                      fontSize: 13,
                      fontWeight:
                          hasUnread ? FontWeight.w500 : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),

            // Time + unread badge
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  lastMsgTime,
                  style: TextStyle(
                    color: hasUnread ? AppColors.primary : AppColors.textHint,
                    fontSize: 11,
                    fontWeight:
                        hasUnread ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
                const SizedBox(height: 4),
                if (hasUnread)
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _buildLastMessagePreview(ConversationModel conv) {
    switch (conv.lastMessageType) {
      case 'image':
        return '📷 Photo';
      case 'sticker':
        return '🎉 Sticker';
      default:
        return conv.lastMessage.isEmpty ? 'No messages yet' : conv.lastMessage;
    }
  }
}

// ─── Empty State ─────────────────────────────────────────────────────────────
class _EmptyConversations extends StatelessWidget {
  final VoidCallback onSearch;
  const _EmptyConversations({required this.onSearch});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.chat_bubble_outline_rounded,
                size: 44, color: AppColors.primary),
          ),
          const SizedBox(height: 20),
          const Text('No conversations yet',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text('Start a new chat by searching for users',
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.4), fontSize: 14)),
          const SizedBox(height: 24),
          TextButton.icon(
            onPressed: onSearch,
            icon: const Icon(Icons.search, color: AppColors.primary),
            label: const Text('Search Users',
                style: TextStyle(color: AppColors.primary)),
          ),
        ],
      ),
    );
  }
}

// ─── Loading Skeleton ─────────────────────────────────────────────────────────
class _ConversationsSkeleton extends StatelessWidget {
  const _ConversationsSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: 8,
      itemBuilder: (_, __) => const _SkeletonTile(),
    );
  }
}

class _SkeletonTile extends StatelessWidget {
  const _SkeletonTile();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              color: AppColors.inputDark,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                    height: 14,
                    width: 120,
                    decoration: BoxDecoration(
                        color: AppColors.inputDark,
                        borderRadius: BorderRadius.circular(6))),
                const SizedBox(height: 8),
                Container(
                    height: 11,
                    width: 200,
                    decoration: BoxDecoration(
                        color: AppColors.inputDark,
                        borderRadius: BorderRadius.circular(6))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
