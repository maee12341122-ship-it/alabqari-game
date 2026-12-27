import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Public Firebase application identifiers are injected at build time. They are
/// not service-account secrets. The backend service account remains server-only.
class AbqariFirebaseConfig {
  AbqariFirebaseConfig._();

  static const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const messagingSenderId =
      String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const webAppId = String.fromEnvironment('FIREBASE_WEB_APP_ID');
  static const androidAppId = String.fromEnvironment('FIREBASE_ANDROID_APP_ID');
  static const authDomain = String.fromEnvironment('FIREBASE_AUTH_DOMAIN');
  static const storageBucket = String.fromEnvironment('FIREBASE_STORAGE_BUCKET');
  static const measurementId = String.fromEnvironment('FIREBASE_MEASUREMENT_ID');
  static const webVapidKey = String.fromEnvironment('FIREBASE_WEB_VAPID_KEY');

  static bool get isConfigured {
    final hasCommon = apiKey.isNotEmpty &&
        messagingSenderId.isNotEmpty && projectId.isNotEmpty;
    if (!hasCommon) return false;
    if (kIsWeb) return webAppId.isNotEmpty && webVapidKey.isNotEmpty;
    return defaultTargetPlatform == TargetPlatform.android &&
        androidAppId.isNotEmpty;
  }

  static FirebaseOptions get currentPlatform {
    if (!isConfigured) {
      throw StateError('Firebase client configuration is incomplete.');
    }
    return FirebaseOptions(
      apiKey: apiKey,
      appId: kIsWeb ? webAppId : androidAppId,
      messagingSenderId: messagingSenderId,
      projectId: projectId,
      authDomain: kIsWeb && authDomain.isNotEmpty ? authDomain : null,
      storageBucket: storageBucket.isNotEmpty ? storageBucket : null,
      measurementId: kIsWeb && measurementId.isNotEmpty ? measurementId : null,
    );
  }
}
