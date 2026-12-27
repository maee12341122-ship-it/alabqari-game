class AppConfig {
  AppConfig._();

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabasePublishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  static const adminConsoleUrl = String.fromEnvironment('ADMIN_CONSOLE_URL');

  static Uri? get adminConsoleUri {
    final uri = Uri.tryParse(adminConsoleUrl.trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
    return uri;
  }

  /// Retained so old Codemagic configurations continue to parse, but no longer
  /// used by the app. All authenticated game operations use Supabase RPC.
  @Deprecated('The custom Node API has been removed from the app architecture.')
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
  /// project; API_BASE_URL is intentionally not required.
  static bool get apiConfigured => supabaseConfigured;
}
