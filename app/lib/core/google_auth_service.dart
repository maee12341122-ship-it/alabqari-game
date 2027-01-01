import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_config.dart';

/// Google account authentication for AL ABQARI.
///
/// Android uses the native Google Sign-In flow so Android can show the
/// device's Google account chooser. Web and other platforms use Supabase's
/// hosted OAuth redirect flow.
class GoogleAuthService {
  GoogleAuthService._();

  static const List<String> _scopes = <String>['email', 'profile'];
  static Future<void>? _initialization;

  static Future<bool> signIn(
    SupabaseClient client, {
    String? expectedEmail,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      final launched = await client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: kIsWeb ? null : AppConfig.authRedirectUrl,
        queryParams: <String, String>{
          'prompt': 'select_account',
          if (expectedEmail != null && expectedEmail.trim().isNotEmpty)
            'login_hint': expectedEmail.trim(),
        },
      );
      if (!launched) {
        throw AuthException('Could not open the Google sign-in page.');
      }
      return true;
    }

    final webClientId = AppConfig.googleWebClientId.trim();
    if (webClientId.isEmpty) {
      throw StateError(
        'Google Web OAuth Client ID is missing. Configure '
        'GOOGLE_WEB_CLIENT_ID in the build environment.',
      );
    }

    final googleSignIn = GoogleSignIn.instance;
    final initialization = _initialization ??= googleSignIn.initialize(
      serverClientId: webClientId,
    );
    try {
      await initialization;
    } catch (_) {
      _initialization = null;
      rethrow;
    }

    if (!googleSignIn.supportsAuthenticate()) {
      throw UnsupportedError(
        'Native Google account selection is not available on this device.',
      );
    }

    try {
      // On Android this uses the platform Google sign-in UI / Credential
      // Manager, which presents accounts already available on the device.
      final googleUser = await googleSignIn.authenticate();
      final expected = expectedEmail?.trim().toLowerCase();
      final selectedEmail = googleUser.email.trim().toLowerCase();
      if (expected != null && expected.isNotEmpty && expected != selectedEmail) {
        throw StateError('google_account_email_mismatch');
      }
      final idToken = googleUser.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw AuthException('Google did not return an identity token.');
      }

      final authorization =
          await googleUser.authorizationClient.authorizationForScopes(_scopes) ??
              await googleUser.authorizationClient.authorizeScopes(_scopes);

      if (authorization.accessToken.isEmpty) {
        throw AuthException('Google did not return an access token.');
      }

      await client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: authorization.accessToken,
      );
      return true;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        return false;
      }
      rethrow;
    }
  }

  /// Clears the app's cached Google account selection on sign-out. This does
  /// not remove Google accounts from the Android device itself.
  static Future<void> signOut() async {
    if (kIsWeb || _initialization == null) return;
    await _initialization;
    await GoogleSignIn.instance.signOut();
  }
}
