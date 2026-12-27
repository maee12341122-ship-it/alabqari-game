import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'api_client.dart';
import 'firebase_config.dart';
import '../features/engagement_hub_screen.dart';

@pragma('vm:entry-point')
Future<void> alabqariFirebaseBackgroundHandler(RemoteMessage message) async {
  if (AbqariFirebaseConfig.isConfigured && Firebase.apps.isEmpty) {
    await Firebase.initializeApp(options: AbqariFirebaseConfig.currentPlatform);
  }
  // Notification data is intentionally minimal. The durable inbox remains
  // the source of truth and is fetched by the app when the user opens it.
}

/// Binds an authenticated player to the device's current FCM registration token.
/// Token refreshes are sent to the trusted API; no Firebase service credential
/// is ever shipped with the Flutter application.
class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  final ApiClient _api = ApiClient();
  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  String? _playerId;
  String? _accessToken;
  String? _deviceId;
  bool _initialized = false;

  Future<bool> initialize() async {
    if (!AbqariFirebaseConfig.isConfigured) return false;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(options: AbqariFirebaseConfig.currentPlatform);
      }
      if (!_initialized) {
        FirebaseMessaging.onBackgroundMessage(alabqariFirebaseBackgroundHandler);
        _initialized = true;
      }
      return true;
    } catch (error) {
      debugPrint('Firebase messaging initialization is unavailable: $error');
      return false;
    }
  }

  Future<bool> bind({
    required String playerId,
    required String accessToken,
    required String deviceId,
    bool requestPermission = false,
  }) async {
    if (!AbqariFirebaseConfig.isConfigured ||
        playerId.isEmpty || accessToken.isEmpty || deviceId.isEmpty) {
      return false;
    }
    try {
      if (!await initialize()) return false;

      _playerId = playerId;
      _accessToken = accessToken;
      _deviceId = deviceId;
      final messaging = FirebaseMessaging.instance;
      await _openedSubscription?.cancel();
      _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen(_openNotifications);
      await _foregroundSubscription?.cancel();
      _foregroundSubscription = FirebaseMessaging.onMessage.listen(_showForegroundNotification);
      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) _openNotifications(initialMessage);
      var permission = await messaging.getNotificationSettings();
      final isAuthorized = permission.authorizationStatus == AuthorizationStatus.authorized ||
          permission.authorizationStatus == AuthorizationStatus.provisional;
      if (!isAuthorized && requestPermission) {
        permission = await messaging.requestPermission(
          alert: true,
          badge: true,
          sound: true,
          provisional: false,
        );
      }
      if (permission.authorizationStatus != AuthorizationStatus.authorized &&
          permission.authorizationStatus != AuthorizationStatus.provisional) {
        return false;
      }

      final token = await messaging.getToken(
        vapidKey: kIsWeb ? AbqariFirebaseConfig.webVapidKey : null,
      );
      if (token == null || token.isEmpty) return false;
      final registered = await _register(token);

      await _tokenSubscription?.cancel();
      _tokenSubscription = messaging.onTokenRefresh.listen((nextToken) {
        unawaited(_register(nextToken));
      });
      return registered;
    } catch (error) {
      debugPrint('Push registration is unavailable: $error');
      return false;
    }
  }

  void _showForegroundNotification(RemoteMessage message) {
    final context = navigatorKey.currentContext;
    if (context == null) return;
    final title = message.notification?.title ?? 'العبقري';
    final body = message.notification?.body ?? '';
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(body.isEmpty ? title : '$title\n$body')),
    );
  }

  void _openNotifications(RemoteMessage message) {
    final navigator = navigatorKey.currentState;
    if (navigator == null) return;
    navigator.push(MaterialPageRoute<void>(
      builder: (_) => const EngagementHubScreen(initialTabIndex: 7),
    ));
  }

  Future<bool> _register(String token) async {
    final playerId = _playerId;
    final accessToken = _accessToken;
    final deviceId = _deviceId;
    if (playerId == null || accessToken == null || deviceId == null) return false;
    try {
      await _api.registerDeviceToken(
        accessToken: accessToken,
        playerId: playerId,
        deviceId: deviceId,
        token: token,
        platform: kIsWeb ? 'web' : 'android',
      );
      return true;
    } catch (error) {
      debugPrint('Push token sync failed: $error');
      return false;
    }
  }

  Future<void> unbind() async {
    final playerId = _playerId;
    final accessToken = _accessToken;
    final deviceId = _deviceId;
    if (AbqariFirebaseConfig.isConfigured) {
      try {
        if (await initialize()) {
          final messaging = FirebaseMessaging.instance;
          if (playerId != null && accessToken != null && deviceId != null) {
            try {
              final token = await messaging.getToken(
                vapidKey: kIsWeb ? AbqariFirebaseConfig.webVapidKey : null,
              );
              if (token != null && token.isNotEmpty) {
                await _api.unregisterDeviceToken(
                  accessToken: accessToken,
                  playerId: playerId,
                  deviceId: deviceId,
                  token: token,
                );
              }
            } catch (error) {
              // If the API is offline, still revoke the local FCM token below;
              // this prevents a shared device from receiving the old account's
              // pushes while the server-side registration is awaiting cleanup.
              debugPrint('Push device unregister request failed: $error');
            }
          }
          await messaging.deleteToken();
        }
      } catch (error) {
        debugPrint('Push token removal failed: $error');
      }
    }
    await _tokenSubscription?.cancel();
    await _openedSubscription?.cancel();
    await _foregroundSubscription?.cancel();
    _tokenSubscription = null;
    _openedSubscription = null;
    _foregroundSubscription = null;
    _playerId = null;
    _accessToken = null;
    _deviceId = null;
  }

  void dispose() {
    unawaited(_tokenSubscription?.cancel());
    unawaited(_openedSubscription?.cancel());
    unawaited(_foregroundSubscription?.cancel());
    _api.close();
  }
}
