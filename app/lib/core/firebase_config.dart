/// Firebase configuration was retired. Notifications are delivered inside the
/// app through Supabase Realtime and do not require external push credentials.
@Deprecated('Use the Supabase in-app notification inbox.')
class AbqariFirebaseConfig {
  AbqariFirebaseConfig._();
  static const bool isConfigured = false;
}
