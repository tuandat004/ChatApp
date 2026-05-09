import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';
import '../services/fcm_service.dart';
import '../services/firebase_auth_service.dart';
import '../services/firestore_service.dart';

// ─── Service Providers ────────────────────────────────────────────────────────
// WHY singletons via Provider: Riverpod caches the instance for the app's
// lifetime — no repeated construction of expensive objects.

final firebaseAuthServiceProvider = Provider<FirebaseAuthService>(
  (ref) => FirebaseAuthService(),
);

final firestoreServiceProvider = Provider<FirestoreService>(
  (ref) => FirestoreService(),
);

final fcmServiceProvider = Provider<FcmService>(
  (ref) => FcmService(),
);

// ─── Repository Provider ─────────────────────────────────────────────────────
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    authService: ref.watch(firebaseAuthServiceProvider),
    firestoreService: ref.watch(firestoreServiceProvider),
    fcmService: ref.watch(fcmServiceProvider),
  );
});

// ─── Auth State Stream ────────────────────────────────────────────────────────
// WHY StreamProvider: GoRouter's redirect listens to this. Any User? change
// (login, logout, token expiry) triggers an automatic route guard check.
final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});

// ─── Current User (full UserModel) ───────────────────────────────────────────
final currentUserProvider = StateProvider<UserModel?>((ref) => null);

// ─── Auth Notifier ────────────────────────────────────────────────────────────
/// Exposes login/register/logout actions to the UI.
class AuthNotifier extends StateNotifier<AsyncValue<UserModel?>> {
  final AuthRepository _repo;
  final StateController<UserModel?> _currentUserController;

  AuthNotifier(this._repo, this._currentUserController)
      : super(const AsyncData(null));

  // ─── Register ───────────────────────────────────────────────
  Future<void> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final user = await _repo.registerWithEmail(
        email: email,
        password: password,
        displayName: displayName,
      );
      _currentUserController.state = user;
      return user;
    });
  }

  // ─── Login with Email ────────────────────────────────────────
  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final user = await _repo.signInWithEmail(email: email, password: password);
      _currentUserController.state = user;
      return user;
    });
  }

  // ─── Google Sign-In ─────────────────────────────────────────
  Future<void> signInWithGoogle() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final user = await _repo.signInWithGoogle();
      _currentUserController.state = user;
      return user;
    });
  }

  // ─── Sign Out ────────────────────────────────────────────────
  Future<void> signOut() async {
    final uid = _repo.currentUid;
    if (uid != null) await _repo.signOut(uid);
    _currentUserController.state = null;
    state = const AsyncData(null);
  }
}

final authNotifierProvider =
    StateNotifierProvider<AuthNotifier, AsyncValue<UserModel?>>((ref) {
  return AuthNotifier(
    ref.watch(authRepositoryProvider),
    ref.read(currentUserProvider.notifier),
  );
});
