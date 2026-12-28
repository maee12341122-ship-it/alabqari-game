import 'package:material_ui/material_ui.dart';

/// Shared navigator key retained for app-wide navigation. Notifications are
/// delivered to the in-app inbox through Supabase Realtime; no push provider
/// or device registration is required.
class PushNotificationService {
  PushNotificationService._();
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
}
