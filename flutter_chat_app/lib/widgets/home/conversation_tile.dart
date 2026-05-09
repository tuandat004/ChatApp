import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/color_constants.dart';
import '../../core/constants/route_constants.dart';
import '../../core/utils/date_utils.dart';
import '../../models/conversation_model.dart';
import '../../models/user_model.dart';
import '../common/avatar_widget.dart';

/// A reusable conversation list tile.
///
/// WHY extracted from HomeScreen?
/// → Keeps HomeScreen focused on layout/data. The tile handles its own
///   display logic (last message preview, unread badge, time formatting).
class ConversationTile extends StatelessWidget {
  final ConversationModel conversation;
  final String myUid;
  final UserModel? otherUser; // null = still loading

  const ConversationTile({
    super.key,
    required this.conversation,
    required this.myUid,
    this.otherUser,
  });

  @override
  Widget build(BuildContext context) {
    final hasUnread = conversation.hasUnread(myUid);
    final lastMsgTime =
        ChatDateUtils.formatConversationTime(conversation.lastMessageAt);

    return InkWell(
      onTap: () {
        if (otherUser == null) return;
        context.push(AppRoutes.chat, extra: {
          'conversation': conversation,
          'otherUser': otherUser,
        });
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            // ─── Avatar ─────────────────────────────────────────
            AvatarWidget(
              photoUrl: conversation.otherUserPhoto(myUid),
              name: conversation.otherUserName(myUid),
              radius: 26,
              showOnline: true,
              isOnline: otherUser?.isOnline ?? false,
            ),
            const SizedBox(width: 14),

            // ─── Name + preview ──────────────────────────────────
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
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _lastMessagePreview(),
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

            // ─── Time + badge ────────────────────────────────────
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  lastMsgTime,
                  style: TextStyle(
                    color:
                        hasUnread ? AppColors.primary : AppColors.textHint,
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

  String _lastMessagePreview() {
    switch (conversation.lastMessageType) {
      case 'image':
        return '📷 Photo';
      case 'sticker':
        return '🎉 Sticker';
      default:
        return conversation.lastMessage.isEmpty
            ? 'No messages yet'
            : conversation.lastMessage;
    }
  }
}
