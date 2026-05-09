import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_model.dart';
import '../repositories/user_repository.dart';
import '../repositories/storage_repository.dart';
import '../services/storage_service.dart';
import 'auth_provider.dart';

// ─── Repositories ─────────────────────────────────────────────────────────────
final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepository(firestoreService: ref.watch(firestoreServiceProvider));
});

// ─── Stream a single user in real time ───────────────────────────────────────
final streamUserProvider =
    StreamProvider.family<UserModel?, String>((ref, uid) {
  return ref.watch(userRepositoryProvider).streamUser(uid);
});

// ─── User Search ─────────────────────────────────────────────────────────────
class UserSearchNotifier extends StateNotifier<AsyncValue<List<UserModel>>> {
  final UserRepository _repo;
  final String _currentUid;

  UserSearchNotifier(this._repo, this._currentUid)
      : super(const AsyncData([]));

  Future<void> search(String query) async {
    if (query.trim().isEmpty) {
      state = const AsyncData([]);
      return;
    }
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _repo.searchUsers(query: query, currentUid: _currentUid),
    );
  }

  void clear() => state = const AsyncData([]);
}

final userSearchProvider =
    StateNotifierProvider<UserSearchNotifier, AsyncValue<List<UserModel>>>(
        (ref) {
  final uid =
      ref.watch(currentUserProvider.select((u) => u?.uid ?? ''));
  return UserSearchNotifier(ref.watch(userRepositoryProvider), uid);
});

// ─── Edit Profile Notifier ────────────────────────────────────────────────────
class ProfileNotifier extends StateNotifier<AsyncValue<void>> {
  final UserRepository _userRepo;
  final StorageRepository _storageRepo;
  final Ref _ref;

  ProfileNotifier(this._userRepo, this._storageRepo, this._ref)
      : super(const AsyncData(null));

  Future<void> updateProfile({
    required String uid,
    String? displayName,
    String? bio,
    File? avatarFile,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      String? photoUrl;
      if (avatarFile != null) {
        photoUrl = await _storageRepo.uploadAvatar(
          file: avatarFile,
          uid: uid,
        );
      }
      await _userRepo.updateProfile(
        uid: uid,
        displayName: displayName,
        bio: bio,
        photoUrl: photoUrl,
      );
      // Refresh currentUser in state
      final updated = await _userRepo.getUser(uid);
      _ref.read(currentUserProvider.notifier).state = updated;
    });
  }
}

final storageRepositoryProvider = Provider<StorageRepository>((ref) {
  return StorageRepository(storageService: StorageService());
});

final profileNotifierProvider =
    StateNotifierProvider<ProfileNotifier, AsyncValue<void>>((ref) {
  return ProfileNotifier(
    ref.watch(userRepositoryProvider),
    ref.watch(storageRepositoryProvider),
    ref,
  );
});
