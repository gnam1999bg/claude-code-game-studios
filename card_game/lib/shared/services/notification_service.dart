import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/firebase_providers.dart';

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService(ref.watch(firebaseFunctionsProvider));
});

class NotificationService {
  final FirebaseFunctions _functions;
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  NotificationService(this._functions);

  /// Request notification permissions and register FCM token.
  Future<bool> initialize() async {
    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        await _registerToken();
        _setupTokenRefresh();
        _setupForegroundHandler();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('NotificationService.initialize error: $e');
      return false;
    }
  }

  /// Register the current FCM token with the backend.
  Future<void> _registerToken() async {
    try {
      final token = await _messaging.getToken();
      if (token != null) {
        await _functions
            .httpsCallable('registerFcmToken')
            .call({'token': token});
      }
    } catch (e) {
      debugPrint('Failed to register FCM token: $e');
    }
  }

  /// Listen for token refreshes and re-register.
  void _setupTokenRefresh() {
    _messaging.onTokenRefresh.listen((newToken) async {
      try {
        await _functions
            .httpsCallable('registerFcmToken')
            .call({'token': newToken});
      } catch (e) {
        debugPrint('Failed to refresh FCM token: $e');
      }
    });
  }

  /// Handle foreground messages.
  void _setupForegroundHandler() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint(
        'Foreground notification: ${message.notification?.title} - ${message.notification?.body}',
      );
    });
  }

  /// Update notification settings on the server.
  Future<void> updateSettings(Map<String, bool> settings) async {
    await _functions
        .httpsCallable('updateNotificationSettings')
        .call(settings);
  }
}
