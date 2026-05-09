import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/color_constants.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../providers/user_provider.dart';
import '../../widgets/common/avatar_widget.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_text_field.dart';

/// Profile / Settings screen.
///
/// Features:
///  • View current profile (avatar, name, bio)
///  • Edit display name & bio
///  • Upload a new avatar photo
///  • Sign out
///
/// WHY ConsumerStatefulWidget?
/// → We need local state for the text controllers AND Riverpod for
///   reading/writing the profile. StatefulWidget alone can't watch providers.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _bioCtrl;

  File? _pendingAvatar;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);
    _nameCtrl = TextEditingController(text: user?.displayName ?? '');
    _bioCtrl = TextEditingController(text: user?.bio ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  // ─── Pick avatar from gallery ────────────────────────────────────────────────
  Future<void> _pickAvatar() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (picked == null) return;
    setState(() => _pendingAvatar = File(picked.path));
  }

  // ─── Save profile ─────────────────────────────────────────────────────────────
  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    final uid = ref.read(currentUserProvider)?.uid;
    if (uid == null) return;

    await ref.read(profileNotifierProvider.notifier).updateProfile(
          uid: uid,
          displayName: _nameCtrl.text.trim(),
          bio: _bioCtrl.text.trim(),
          avatarFile: _pendingAvatar,
        );

    final result = ref.read(profileNotifierProvider);
    if (!mounted) return;

    result.when(
      data: (_) {
        setState(() {
          _isEditing = false;
          _pendingAvatar = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Profile updated ✓'),
            backgroundColor: AppColors.online,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      },
      loading: () {},
      error: (e, _) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  // ─── Sign out ─────────────────────────────────────────────────────────────────
  Future<void> _signOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.cardDark,
        title: const Text('Sign out',
            style: TextStyle(color: Colors.white)),
        content: const Text('Are you sure you want to sign out?',
            style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign out',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(authNotifierProvider.notifier).signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final profileState = ref.watch(profileNotifierProvider);
    final isSaving = profileState is AsyncLoading;

    return Scaffold(
      backgroundColor: AppColors.scaffoldDark,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceDark,
        title: const Text('Profile'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
        actions: [
          if (!_isEditing)
            TextButton(
              onPressed: () => setState(() => _isEditing = true),
              child: const Text('Edit',
                  style: TextStyle(color: AppColors.primary,
                      fontWeight: FontWeight.w600)),
            )
          else
            TextButton(
              onPressed: () => setState(() {
                _isEditing = false;
                _pendingAvatar = null;
                final u = ref.read(currentUserProvider);
                _nameCtrl.text = u?.displayName ?? '';
                _bioCtrl.text = u?.bio ?? '';
              }),
              child: const Text('Cancel',
                  style: TextStyle(color: AppColors.textHint)),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // ─── Avatar ────────────────────────────────────────────────────
              _AvatarSection(
                photoUrl: user?.photoUrl,
                name: user?.displayName ?? 'U',
                pendingAvatar: _pendingAvatar,
                isEditing: _isEditing,
                onPickAvatar: _pickAvatar,
              ),
              const SizedBox(height: 32),

              // ─── Info card ─────────────────────────────────────────────────
              Container(
                decoration: BoxDecoration(
                  color: AppColors.cardDark,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Email (read-only)
                    _InfoRow(
                      icon: Icons.email_outlined,
                      label: 'Email',
                      value: user?.email ?? '—',
                    ),
                    const Divider(color: AppColors.border, height: 28),

                    // Display name
                    if (_isEditing) ...[
                      AppTextField(
                        controller: _nameCtrl,
                        label: 'Display Name',
                        hint: 'Your name',
                        prefixIcon: Icons.person_outline,
                        validator: AppValidators.displayName,
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        controller: _bioCtrl,
                        label: 'Bio',
                        hint: 'Tell people about yourself…',
                        prefixIcon: Icons.info_outline,
                        maxLines: 3,
                      ),
                    ] else ...[
                      _InfoRow(
                        icon: Icons.person_outline,
                        label: 'Name',
                        value: user?.displayName ?? '—',
                      ),
                      const Divider(color: AppColors.border, height: 28),
                      _InfoRow(
                        icon: Icons.info_outline,
                        label: 'Bio',
                        value: (user?.bio?.isNotEmpty == true)
                            ? user!.bio!
                            : 'No bio yet.',
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ─── Save button ───────────────────────────────────────────────
              if (_isEditing) ...[
                AppButton(
                  label: 'Save Changes',
                  onPressed: _saveProfile,
                  isLoading: isSaving,
                  icon: Icons.check_rounded,
                ),
                const SizedBox(height: 16),
              ],

              // ─── Stats card ────────────────────────────────────────────────
              if (!_isEditing) ...[
                _StatsCard(
                  memberSince: user?.createdAt,
                  isOnline: user?.isOnline ?? false,
                ),
                const SizedBox(height: 24),
              ],

              // ─── Sign out ──────────────────────────────────────────────────
              if (!_isEditing)
                DangerButton(
                  label: 'Sign Out',
                  onPressed: _signOut,
                ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Avatar section ──────────────────────────────────────────────────────────

class _AvatarSection extends StatelessWidget {
  final String? photoUrl;
  final String name;
  final File? pendingAvatar;
  final bool isEditing;
  final VoidCallback onPickAvatar;

  const _AvatarSection({
    required this.photoUrl,
    required this.name,
    required this.pendingAvatar,
    required this.isEditing,
    required this.onPickAvatar,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Glow ring behind avatar
        Container(
          width: 110,
          height: 110,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                AppColors.primary.withValues(alpha: 0.35),
                Colors.transparent,
              ],
            ),
          ),
        ),
        // Avatar itself
        pendingAvatar != null
            ? CircleAvatar(
                radius: 48,
                backgroundImage: FileImage(pendingAvatar!),
              )
            : AvatarWidget(
                photoUrl: photoUrl,
                name: name,
                radius: 48,
              ),
        // Camera button when editing
        if (isEditing)
          Positioned(
            right: 0,
            bottom: 0,
            child: GestureDetector(
              onTap: onPickAvatar,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.camera_alt_rounded,
                    color: Colors.white, size: 18),
              ),
            ),
          ),
      ],
    );
  }
}

// ─── Info row ────────────────────────────────────────────────────────────────

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.primary, size: 20),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(
                      color: AppColors.textHint, fontSize: 11)),
              const SizedBox(height: 2),
              Text(value,
                  style: const TextStyle(
                      color: AppColors.textPrimary, fontSize: 14)),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Stats card ──────────────────────────────────────────────────────────────

class _StatsCard extends StatelessWidget {
  final DateTime? memberSince;
  final bool isOnline;

  const _StatsCard({this.memberSince, required this.isOnline});

  @override
  Widget build(BuildContext context) {
    final since = memberSince != null
        ? '${memberSince!.day}/${memberSince!.month}/${memberSince!.year}'
        : '—';

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _StatItem(
            icon: Icons.calendar_today_outlined,
            label: 'Member since',
            value: since,
          ),
          Container(width: 1, height: 40, color: AppColors.border),
          _StatItem(
            icon: isOnline
                ? Icons.circle
                : Icons.circle_outlined,
            label: 'Status',
            value: isOnline ? 'Online' : 'Offline',
            iconColor: isOnline ? AppColors.online : AppColors.textHint,
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? iconColor;

  const _StatItem({
    required this.icon,
    required this.label,
    required this.value,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: iconColor ?? AppColors.primary, size: 18),
        const SizedBox(height: 6),
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 14)),
        const SizedBox(height: 2),
        Text(label,
            style: const TextStyle(
                color: AppColors.textHint, fontSize: 11)),
      ],
    );
  }
}
