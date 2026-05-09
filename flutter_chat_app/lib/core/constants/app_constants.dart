/// Global application constants.
/// Centralising every magic string here means a single rename
/// updates the whole codebase — never use raw strings for collection names.
class AppConstants {
  AppConstants._(); // prevent instantiation

  // ─── App Info ────────────────────────────────────────────────
  static const String appName = 'ChatApp';
  static const String appVersion = '1.0.0';

  // ─── Firestore Collection Names ──────────────────────────────
  // WHY: constants prevent typos that are silent runtime bugs.
  static const String usersCollection = 'users';
  static const String conversationsCollection = 'conversations';
  static const String messagesSubcollection = 'messages';
  static const String typingSubcollection = 'typing';

  // ─── Storage Paths ───────────────────────────────────────────
  static const String avatarsStoragePath = 'avatars';
  static const String chatImagesStoragePath = 'chat_images';

  // ─── Pagination ──────────────────────────────────────────────
  // WHY: loading 20 messages at a time keeps RAM low and Firestore reads cheap.
  static const int messagesPageSize = 20;
  static const int usersPageSize = 20;

  // ─── Presence ────────────────────────────────────────────────
  // How long (ms) before we consider a user offline after no heartbeat
  static const int onlineThresholdMs = 120000; // 2 minutes

  // ─── Image Constraints ───────────────────────────────────────
  static const int avatarMaxSizeKb = 500;     // compress to ≤500 KB
  static const int chatImageMaxSizeKb = 1024; // compress to ≤1 MB
  static const int imageQuality = 75;          // JPEG quality 0-100

  // ─── Message Types ───────────────────────────────────────────
  static const String msgTypeText = 'text';
  static const String msgTypeImage = 'image';
  static const String msgTypeSticker = 'sticker';
  static const String msgTypeSystem = 'system';

  // ─── Shared Preferences Keys ─────────────────────────────────
  static const String prefThemeMode = 'theme_mode';
}
