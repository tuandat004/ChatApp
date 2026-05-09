import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Low-level wrapper around FirebaseAuth and GoogleSignIn.
///
/// WHY a dedicated service (not calling FirebaseAuth directly in the UI)?
/// → Testability: we can swap this for a mock during tests.
/// → Single responsibility: all auth side-effects live here.
/// → Repositories call this service; they don't know Firebase exists.
class FirebaseAuthService {
  final FirebaseAuth _auth;
  final GoogleSignIn _googleSignIn;

  FirebaseAuthService({
    FirebaseAuth? auth,
    GoogleSignIn? googleSignIn,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _googleSignIn = googleSignIn ?? GoogleSignIn();

  // ─── Current User ─────────────────────────────────────────────
  User? get currentUser => _auth.currentUser;
  String? get currentUid => _auth.currentUser?.uid;

  /// Stream that emits whenever auth state changes (login / logout).
  /// WHY stream: GoRouter listens to this and redirects automatically.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // ─── Email & Password ─────────────────────────────────────────

  /// Registers a new user. Returns the [UserCredential] on success.
  Future<UserCredential> registerWithEmail({
    required String email,
    required String password,
  }) async {
    return _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  /// Signs in with email + password.
  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // ─── Google Sign-In ───────────────────────────────────────────

  /// Opens the Google account picker, exchanges tokens with Firebase.
  /// Returns null if the user cancels the picker.
  Future<UserCredential?> signInWithGoogle() async {
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) return null; // user cancelled

    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    return _auth.signInWithCredential(credential);
  }

  // ─── Sign Out ─────────────────────────────────────────────────

  Future<void> signOut() async {
    await Future.wait([
      _auth.signOut(),
      _googleSignIn.signOut(),
    ]);
  }

  // ─── Forgot Password ─────────────────────────────────────────

  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }
}
