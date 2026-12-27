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

/// Binds an authenticated player to the device's Firebase Installation ID.
/// The backend supports legacy FCM tokens during rollout, but new app builds
/// register FIDs and the trusted server sends with the matching FID field.
class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  final ApiClient _api = ApiClient();
  StreamSubscription<String>? _fidSubscription;
  StreamSubscription<String>? _unregisteredSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  String? _playerId;
  String? _accessToken;
  String? _deviceId;
  String? _installationId;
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

      final registration = Completer<bool>();
      await _fidSubscription?.cancel();
      _fidSubscription = messaging.onRegistered.listen((fid) {
        _installationId = fid;
        unawaited(_register(fid).then((registered) {
          if (!registration.isCompleted) registration.complete(registered);
        }));
      }, onError: (Object error) {
        debugPrint('Firebase Installation ID registration failed: $error');
        if (!registration.isCompleted) registration.complete(false);
      });

      await _unregisteredSubscription?.cancel();
      _unregisteredSubscription = messaging.onUnregistered.listen((fid) {
        if (_installationId == fid) _installationId = null;
        unawaited(_unregisterFid(fid));
      });

      // The FID arrives asynchronously through onRegistered. Subscribe first,
      // then call register; this is required on Web and refreshes the callback
      // on Android after notification permission has been granted.
      await messaging.register(
        vapidKey: kIsWeb ? AbqariFirebaseConfig.webVapidKey : null,
      );
      return await registration.future.timeout(
        const Duration(seconds: 15),
        onTimeout: () => false,
      );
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

  Future<bool> _register(String fid) async {
    final playerId = _playerId;
    final accessToken = _accessToken;
    final deviceId = _deviceId;
    if (playerId == null || accessToken == null || deviceId == null) return false;
    try {
      await _api.registerDeviceFid(
        accessToken: accessToken,
        playerId: playerId,
        deviceId: deviceId,
        fid: fid,
        platform: kIsWeb ? 'web' : 'android',
      );
      return true;
    } catch (error) {
      debugPrint('Push installation ID sync failed: $error');
      return false;
    }
  }

  Future<void> _unregisterFid(String fid) async {
    final playerId = _playerId;
    final accessToken = _accessToken;
    final deviceId = _deviceId;
    if (playerId == null || accessToken == null || deviceId == null) return;
    try {
      await _api.unregisterDeviceFid(
        accessToken: accessToken,
        playerId: playerId,
        deviceId: deviceId,
        fid: fid,
      );
    } catch (error) {
      debugPrint('Push installation ID unregister request failed: $error');
    }
  }

  Future<void> unbind() async {
    final fid = _installationId;
    if (fid != null) {
      // Detach the FID from this player but keep the Firebase installation
      // registered. A later account login on the same device can bind it again.
      await _unregisterFid(fid);
    }
    await _fidSubscription?.cancel();
    await _unregisteredSubscription?.cancel();
    await _openedSubscription?.cancel();
    await _foregroundSubscription?.cancel();
    _fidSubscription = null;
    _unregisteredSubscription = null;
    _openedSubscription = null;
    _foregroundSubscription = null;
    _playerId = null;
    _accessToken = null;
    _deviceId = null;
    _installationId = null;
  }

  void dispose() {
    unawaited(_fidSubscription?.cancel());
    unawaited(_unregisteredSubscription?.cancel());
    unawaited(_openedSubscription?.cancel());
    unawaited(_foregroundSubscription?.cancel());
    _api.close();
  }
}
