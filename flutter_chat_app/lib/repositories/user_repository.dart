import '../models/user_model.dart';
import '../services/firestore_service.dart';

/// Handles user profile operations and search.
class UserRepository {
  final FirestoreService _firestoreService;

  UserRepository({required FirestoreService firestoreService})
      : _firestoreService = firestoreService;

  Future<UserModel?> getUser(String uid) => _firestoreService.getUser(uid);

  Stream<UserModel?> streamUser(String uid) =>
      _firestoreService.streamUser(uid);

  /// Update display name, bio, or photo URL.
  Future<void> updateProfile({
    required String uid,
    String? displayName,
    String? bio,
    String? photoUrl,
  }) async {
    final updates = <String, dynamic>{};
    if (displayName != null) {
      updates['displayName'] = displayName;
      updates['displayNameLower'] = displayName.toLowerCase();
    }
    if (bio != null) updates['bio'] = bio;
    if (photoUrl != null) updates['photoUrl'] = photoUrl;

    if (updates.isNotEmpty) {
      await _firestoreService.updateUser(uid, updates);
    }
  }

  /// Search users by display name. Excludes the current user.
  Future<List<UserModel>> searchUsers({
    required String query,
    required String currentUid,
  }) {
    return _firestoreService.searchUsers(
      query: query,
      currentUid: currentUid,
    );
  }

  Future<void> setOnline(String uid) => _firestoreService.setOnline(uid);
  Future<void> setOffline(String uid) => _firestoreService.setOffline(uid);
}
