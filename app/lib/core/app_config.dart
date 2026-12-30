class AppConfig {
  AppConfig._();

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabasePublishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  /// Public Google OAuth Web Client ID used as Android serverClientId.
  static const googleWebClientId =
      String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
  /// Web redirects return to the current origin; Android uses the registered
  /// application deep link configured in AndroidManifest.xml and Supabase Auth.
  static String get authRedirectUrl {
    final base = Uri.base;
    if (base.scheme == 'https' || base.scheme == 'http') return base.origin;
    return 'com.alabqari.alabqari://login-callback/';
  }

  static bool get supabaseConfigured {
    final uri = Uri.tryParse(supabaseUrl);
    return uri != null &&
        uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        supabasePublishableKey.startsWith('sb_publishable_');
  }

  /// Backward-compatible alias: all cloud operations use Supabase RPC/RLS.
  static bool get apiConfigured => supabaseConfigured;
}
