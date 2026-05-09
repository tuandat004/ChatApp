import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import '../services/firebase_auth_service.dart';
import '../services/firestore_service.dart';
import '../services/fcm_service.dart';

/// Auth repository — orchestrates auth + user-document creation.
///
/// WHY a repository over calling the service directly?
/// → The repository owns the BUSINESS RULE:
///   "after login, always sync the user to Firestore and update FCM token".
///   The service just knows HOW to call Firebase. The repository knows WHEN.
class AuthRepository {
  final FirebaseAuthService _authService;
  final FirestoreService _firestoreService;
  final FcmService _fcmService;

  AuthRepository({
    required FirebaseAuthService authService,
    required FirestoreService firestoreService,
    required FcmService fcmService,
  })  : _authService = authService,
        _firestoreService = firestoreService,
        _fcmService = fcmService;

  User? get currentUser => _authService.currentUser;
  String? get currentUid => _authService.currentUid;
  Stream<User?> get authStateChanges => _authService.authStateChanges;

  // ─── Register ─────────────────────────────────────────────────

  Future<UserModel> registerWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final cred = await _authService.registerWithEmail(
      email: email,
      password: password,
    );
    final firebaseUser = cred.user!;

    // Update Firebase Auth display name
    await firebaseUser.updateDisplayName(displayName);

    final user = UserModel(
      uid: firebaseUser.uid,
      email: email,
      displayName: displayName,
      isOnline: true,
      createdAt: DateTime.now(),
      fcmToken: await _fcmService.getToken(),
    );

    await _firestoreService.setUser(user);
    // Store a lowercase copy for search
    await _firestoreService.updateUser(firebaseUser.uid, {
      'displayNameLower': displayName.toLowerCase(),
    });

    return user;
  }

  // ─── Login ────────────────────────────────────────────────────

  Future<UserModel> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final cred = await _authService.signInWithEmail(
      email: email,
      password: password,
    );
    return _postLogin(cred.user!);
  }

  Future<UserModel?> signInWithGoogle() async {
    final cred = await _authService.signInWithGoogle();
    if (cred == null) return null; // user cancelled
    return _postLogin(cred.user!);
  }

  // ─── Sign Out ─────────────────────────────────────────────────

  Future<void> signOut(String uid) async {
    await _firestoreService.setOffline(uid);
    await _authService.signOut();
  }

  // ─── Private ─────────────────────────────────────────────────

  /// After any successful login, sync Firestore and refresh FCM token.
  Future<UserModel> _postLogin(User firebaseUser) async {
    final fcmToken = await _fcmService.getToken();

    final userData = {
      'email': firebaseUser.email ?? '',
      'displayName': firebaseUser.displayName ?? 'User',
      'displayNameLower':
          (firebaseUser.displayName ?? 'user').toLowerCase(),
      'photoUrl': firebaseUser.photoURL,
      'isOnline': true,
      'lastSeen': DateTime.now().millisecondsSinceEpoch,
      'fcmToken': fcmToken,
    };

    await _firestoreService.updateUser(firebaseUser.uid, userData);

    final user = await _firestoreService.getUser(firebaseUser.uid);
    return user ??
        UserModel(
          uid: firebaseUser.uid,
          email: firebaseUser.email ?? '',
          displayName: firebaseUser.displayName ?? 'User',
          photoUrl: firebaseUser.photoURL,
          isOnline: true,
          createdAt: DateTime.now(),
        );
  }
}
