import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Keeps a password-recovery event available even when the deep link arrives
/// before the account tab has been opened.
class AuthRecoveryStatus {
  AuthRecoveryStatus._();

  static final ValueNotifier<bool> pending = ValueNotifier<bool>(false);
  static StreamSubscription<AuthState>? _subscription;

  static void attach(SupabaseClient client) {
    unawaited(_subscription?.cancel());
    _subscription = client.auth.onAuthStateChange.listen((state) {
      if (state.event == AuthChangeEvent.passwordRecovery) {
        pending.value = true;
      }
    });
  }

  static void clear() => pending.value = false;
}
