import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Wraps Firebase Cloud Messaging (FCM).
/// Phase 1: token management only.
/// Phase 2: foreground / background notification handling.
class FcmService {
  final FirebaseMessaging _messaging;

  FcmService({FirebaseMessaging? messaging})
      : _messaging = messaging ?? FirebaseMessaging.instance;

  /// Request notification permission (required on iOS / macOS).
  Future<bool> requestPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  /// Returns the FCM registration token for this device.
  /// Store this in Firestore so the server can send targeted pushes.
  Future<String?> getToken() async {
    try {
      return await _messaging.getToken();
    } catch (e) {
      debugPrint('FCM getToken error: $e');
      return null;
    }
  }

  /// Listen for token refreshes and update Firestore accordingly.
  Stream<String> get onTokenRefresh => _messaging.onTokenRefresh;

  /// Foreground message stream.
  Stream<RemoteMessage> get onMessage => FirebaseMessaging.onMessage;
}
