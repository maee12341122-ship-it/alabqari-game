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

/// Binds an authenticated player to the device's Firebase Cloud Messaging
/// registration token. The database stores the binding; a Supabase Edge
/// Function sends notifications through the FCM HTTP v1 API.
class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  final ApiClient _api = ApiClient();
  StreamSubscription<String>? _tokenRefreshSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  String? _playerId;
  String? _accessToken;
  String? _deviceId;
  String? _registrationToken;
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

      await _tokenRefreshSubscription?.cancel();
      _tokenRefreshSubscription = messaging.onTokenRefresh.listen((token) {
        _registrationToken = token;
        unawaited(_register(token));
      }, onError: (Object error) {
        debugPrint('Firebase Cloud Messaging token refresh failed: $error');
      });

      final token = await messaging.getToken(
        vapidKey: kIsWeb ? AbqariFirebaseConfig.webVapidKey : null,
      );
      if (token == null || token.isEmpty) return false;
      _registrationToken = token;
      return await _register(token);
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
      debugPrint('Push registration-token sync failed: $error');
      return false;
    }
  }

  Future<void> _unregisterToken(String token) async {
    final playerId = _playerId;
    final accessToken = _accessToken;
    final deviceId = _deviceId;
    if (playerId == null || accessToken == null || deviceId == null) return;
    try {
      await _api.unregisterDeviceToken(
        accessToken: accessToken,
        playerId: playerId,
        deviceId: deviceId,
        token: token,
      );
    } catch (error) {
      debugPrint('Push registration-token unregister request failed: $error');
    }
  }

  Future<void> unbind() async {
    final token = _registrationToken;
    if (token != null) {
      // Detach this account/device binding without deleting the FCM token.
      // A later login can safely bind the same installation again.
      await _unregisterToken(token);
    }
    await _tokenRefreshSubscription?.cancel();
    await _openedSubscription?.cancel();
    await _foregroundSubscription?.cancel();
    _tokenRefreshSubscription = null;
    _openedSubscription = null;
    _foregroundSubscription = null;
    _playerId = null;
    _accessToken = null;
    _deviceId = null;
    _registrationToken = null;
  }

  void dispose() {
    unawaited(_tokenRefreshSubscription?.cancel());
    unawaited(_openedSubscription?.cancel());
    unawaited(_foregroundSubscription?.cancel());
    _api.close();
  }
}
