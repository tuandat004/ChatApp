import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/color_constants.dart';
import '../../core/utils/date_utils.dart';
import '../../models/message_model.dart';

/// Renders a single chat message bubble.
///
/// Design decisions:
/// • isSentByMe controls alignment (right vs left) and color scheme.
/// • Deleted messages show a placeholder — we never hard-delete from Firestore
///   so all clients see a consistent "deleted" state.
/// • Images use CachedNetworkImage with a loading shimmer placeholder.
class MessageBubble extends StatelessWidget {
  final MessageModel message;
  final bool isSentByMe;
  final VoidCallback? onLongPress;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isSentByMe,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isSentByMe ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: onLongPress,
        child: Container(
          margin: EdgeInsets.only(
            bottom: 4,
            left: isSentByMe ? 60 : 0,
            right: isSentByMe ? 0 : 60,
          ),
          child: Column(
            crossAxisAlignment: isSentByMe
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              _buildBubble(context),
              const SizedBox(height: 2),
              _buildTimestamp(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBubble(BuildContext context) {
    if (message.isDeleted) return _buildDeletedBubble();

    switch (message.type) {
      case AppConstants.msgTypeImage:
        return _buildImageBubble(context);
      case AppConstants.msgTypeSticker:
        return _buildStickerBubble();
      case AppConstants.msgTypeSystem:
        return _buildSystemMessage();
      default:
        return _buildTextBubble();
    }
  }

  // ─── Text Bubble ─────────────────────────────────────────────────
  Widget _buildTextBubble() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isSentByMe ? AppColors.bubbleSent : AppColors.bubbleReceived,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(18),
          topRight: const Radius.circular(18),
          bottomLeft: Radius.circular(isSentByMe ? 18 : 4),
          bottomRight: Radius.circular(isSentByMe ? 4 : 18),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        message.content,
        style: TextStyle(
          color: isSentByMe ? Colors.white : AppColors.textPrimary,
          fontSize: 14,
          height: 1.4,
        ),
      ),
    );
  }

  // ─── Image Bubble ─────────────────────────────────────────────────
  Widget _buildImageBubble(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: GestureDetector(
        onTap: () => _showFullImage(context),
        child: CachedNetworkImage(
          imageUrl: message.content,
          width: 220,
          height: 180,
          fit: BoxFit.cover,
          placeholder: (_, __) => Container(
            width: 220,
            height: 180,
            color: AppColors.inputDark,
            child: const Center(
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: AppColors.primary),
            ),
          ),
          errorWidget: (_, __, ___) => Container(
            width: 220,
            height: 60,
            color: AppColors.inputDark,
            child: const Icon(Icons.broken_image_outlined,
                color: AppColors.textHint),
          ),
        ),
      ),
    );
  }

  void _showFullImage(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(backgroundColor: Colors.black),
          body: Center(
            child: InteractiveViewer(
              child: CachedNetworkImage(imageUrl: message.content),
            ),
          ),
        ),
      ),
    );
  }

  // ─── Sticker Bubble ───────────────────────────────────────────────
  Widget _buildStickerBubble() {
    return Text(
      message.content, // sticker stored as emoji string
      style: const TextStyle(fontSize: 48),
    );
  }

  // ─── Deleted Bubble ───────────────────────────────────────────────
  Widget _buildDeletedBubble() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.inputDark,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: const Text(
        '🚫 Message deleted',
        style: TextStyle(
            color: AppColors.textHint,
            fontSize: 13,
            fontStyle: FontStyle.italic),
      ),
    );
  }

  // ─── System Message ───────────────────────────────────────────────
  Widget _buildSystemMessage() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.inputDark,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message.content,
        style: const TextStyle(color: AppColors.textHint, fontSize: 12),
        textAlign: TextAlign.center,
      ),
    );
  }

  // ─── Timestamp ────────────────────────────────────────────────────
  Widget _buildTimestamp() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          ChatDateUtils.formatTime(message.createdAt),
          style: const TextStyle(color: AppColors.textHint, fontSize: 10),
        ),
        if (isSentByMe) ...[
          const SizedBox(width: 4),
          Icon(
            message.seenBy.length > 1
                ? Icons.done_all_rounded
                : Icons.done_rounded,
            size: 13,
            color: message.seenBy.length > 1
                ? AppColors.primary
                : AppColors.textHint,
          ),
        ],
      ],
    );
  }
}
