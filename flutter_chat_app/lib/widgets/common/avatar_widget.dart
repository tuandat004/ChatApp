import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/constants/color_constants.dart';

/// A re-usable avatar widget that supports:
///   • Network image (cached) with fallback initials
///   • Online/offline indicator dot
///   • Hero animation-ready (wrap with Hero externally if needed)
///
/// Used in: AppBar, ConversationTile, ChatScreen, ProfileScreen
class AvatarWidget extends StatelessWidget {
  final String? photoUrl;
  final String name;
  final double radius;
  final bool showOnline;
  final bool isOnline;

  const AvatarWidget({
    super.key,
    this.photoUrl,
    required this.name,
    this.radius = 24,
    this.showOnline = false,
    this.isOnline = false,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        _buildAvatar(),
        if (showOnline) _buildOnlineDot(),
      ],
    );
  }

  Widget _buildAvatar() {
    if (photoUrl != null && photoUrl!.isNotEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.inputDark,
        child: ClipOval(
          child: CachedNetworkImage(
            imageUrl: photoUrl!,
            width: radius * 2,
            height: radius * 2,
            fit: BoxFit.cover,
            placeholder: (_, __) => _buildInitials(),
            errorWidget: (_, __, ___) => _buildInitials(),
          ),
        ),
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: _avatarColor(),
      child: _buildInitials(),
    );
  }

  Widget _buildInitials() {
    final initials = name.isNotEmpty
        ? name.trim().split(' ').map((w) => w[0]).take(2).join().toUpperCase()
        : '?';
    return Text(
      initials,
      style: TextStyle(
        color: Colors.white,
        fontSize: radius * 0.65,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildOnlineDot() {
    final dotSize = radius * 0.42;
    return Positioned(
      right: -1,
      bottom: -1,
      child: Container(
        width: dotSize,
        height: dotSize,
        decoration: BoxDecoration(
          color: isOnline ? AppColors.online : AppColors.border,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.surfaceDark, width: 1.5),
        ),
      ),
    );
  }

  /// Deterministic color from first character — consistent across sessions.
  Color _avatarColor() {
    const colors = [
      Color(0xFF6C63FF),
      Color(0xFF00BFA5),
      Color(0xFFFF6B6B),
      Color(0xFFFFB347),
      Color(0xFF4FC3F7),
      Color(0xFFBA68C8),
      Color(0xFF81C784),
      Color(0xFFFF8A65),
    ];
    final idx = name.isNotEmpty ? name.codeUnitAt(0) % colors.length : 0;
    return colors[idx];
  }
}
