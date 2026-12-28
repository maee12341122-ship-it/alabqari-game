class AppConfig {
  AppConfig._();

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabasePublishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  /// Trusted Backend base URL used only for operations that require server-side
  /// authorization (wallet adjustments, player status and notification jobs).
  /// Never place a Supabase service-role key in the Flutter app.
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL');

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

  /// Existing screens use this flag to decide whether cloud actions are
  /// available. Cloud actions now depend only on the authenticated Supabase
  /// project; API_BASE_URL is only required for privileged admin operations.
  static bool get apiConfigured => supabaseConfigured;
}
