class AppConfig {
  AppConfig._();

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabasePublishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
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

  static bool get apiConfigured {
    final uri = Uri.tryParse(apiBaseUrl);
    if (uri == null || uri.host.isEmpty) return false;
    if (uri.scheme == 'https') return true;
    return uri.scheme == 'http' &&
        {'localhost', '127.0.0.1', '10.0.2.2'}.contains(uri.host);
  }
}
