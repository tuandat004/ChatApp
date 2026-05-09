import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/color_constants.dart';
import '../../core/constants/route_constants.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/user_provider.dart';
import '../../widgets/common/user_avatar.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final searchState = ref.watch(userSearchProvider);

    return Scaffold(
      backgroundColor: AppColors.scaffoldDark,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceDark,
        title: TextField(
          controller: _searchCtrl,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Search by name…',
            hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.4)),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding: EdgeInsets.zero,
          ),
          onChanged: (val) =>
              ref.read(userSearchProvider.notifier).search(val),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => context.pop(),
        ),
        actions: [
          if (_searchCtrl.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear, color: AppColors.textHint),
              onPressed: () {
                _searchCtrl.clear();
                ref.read(userSearchProvider.notifier).clear();
              },
            ),
        ],
      ),
      body: searchState.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (e, _) => Center(
          child: Text('Error: $e',
              style: const TextStyle(color: AppColors.error)),
        ),
        data: (users) {
          if (users.isEmpty && _searchCtrl.text.isNotEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.person_search_rounded,
                      size: 60, color: AppColors.textHint),
                  const SizedBox(height: 16),
                  Text(
                    'No users found for "${_searchCtrl.text}"',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            );
          }
          if (users.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.search_rounded,
                      size: 64, color: AppColors.textHint),
                  const SizedBox(height: 16),
                  Text(
                    'Search for people to chat with',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.4), fontSize: 15),
                  ),
                ],
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: users.length,
            separatorBuilder: (_, __) => const Divider(
                indent: 72, height: 1, color: AppColors.divider),
            itemBuilder: (context, i) =>
                _UserTile(user: users[i]),
          );
        },
      ),
    );
  }
}

class _UserTile extends ConsumerWidget {
  final UserModel user;
  const _UserTile({required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: UserAvatar(
        photoUrl: user.photoUrl,
        name: user.displayName,
        radius: 24,
        showOnline: true,
        isOnline: user.isOnline,
      ),
      title: Text(user.displayName,
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.w500)),
      subtitle: Text(
        user.bio ?? user.email,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
      ),
      trailing: user.isOnline
          ? const Text('Online',
              style: TextStyle(color: AppColors.online, fontSize: 11))
          : null,
      onTap: () async {
        final me = ref.read(currentUserProvider);
        if (me == null) return;

        final conv = await ref
            .read(chatNotifierProvider.notifier)
            .getOrCreateConversation(me: me, other: user);

        if (context.mounted) {
          context.push(AppRoutes.chat, extra: {
            'conversation': conv,
            'otherUser': user,
          });
        }
      },
    );
  }
}
