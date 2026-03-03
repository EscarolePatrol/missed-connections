import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import '../../../core/constants/firestore_paths.dart';

class NotificationService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Request notification permissions and register FCM token.
  Future<void> initialize(String userId) async {
    // Request permissions
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional) {
      // Get FCM token
      final token = await _messaging.getToken();
      if (token != null) {
        await _saveToken(userId, token);
      }

      // Listen for token refreshes
      _messaging.onTokenRefresh.listen((newToken) {
        _saveToken(userId, newToken);
      });
    }
  }

  Future<void> _saveToken(String userId, String token) async {
    await _firestore.doc(FirestorePaths.user(userId)).update({
      'fcmToken': token,
    });
  }

  /// Configure foreground message handling.
  void configureForegroundMessages({
    required void Function(RemoteMessage) onMessage,
  }) {
    FirebaseMessaging.onMessage.listen(onMessage);
  }

  /// Get the message that opened the app from terminated state.
  Future<RemoteMessage?> getInitialMessage() {
    return _messaging.getInitialMessage();
  }

  /// Listen for messages that open the app from background.
  void onMessageOpenedApp({
    required void Function(RemoteMessage) onMessage,
  }) {
    FirebaseMessaging.onMessageOpenedApp.listen(onMessage);
  }
}
