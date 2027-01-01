import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uqi_flutter/uqi_client.dart';

/// Optional UQI connection for new stages 1001–5000.
/// The game's own Supabase client and local progress store remain unchanged.
class UqiGameService {
  UqiGameService._();

  static const gameCode = 'little_genius';
  static const _url = 'https://tvcxlktwbfcprbiyvink.supabase.co';
  static const _publishableKey = 'sb_publishable_cqPrRDVATeYXdu57-hIV1Q_b5Tw3usy';

  static final SupabaseClient _supabase = SupabaseClient(
    _url,
    _publishableKey,
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );
  static final UqiClient client = UqiClient(supabase: _supabase);

  // A separate key keeps UQI identity isolated from the game's own Supabase
  // account/session and from the other game using this same UQI project.
  static const _sessionStorageKey = 'uqi.auth.session.little_genius';
  static final SharedPreferencesAsync _preferences = SharedPreferencesAsync();
  static bool _authListenerAttached = false;
  static Future<void>? _session;

  static void _attachSessionPersistence() {
    if (_authListenerAttached) return;
    _authListenerAttached = true;
    _supabase.auth.onAuthStateChange.listen(
      (state) {
        final activeSession = state.session;
        if (activeSession != null) {
          unawaited(_saveSession(activeSession));
        } else if (state.event == AuthChangeEvent.signedOut) {
          unawaited(_clearSession());
        }
      },
      onError: (Object _, StackTrace __) {
        // Auth request errors are handled by the caller; never leak a stream
        // error into the game's global error zone.
      },
    );
  }

  static Future<void> _saveSession(Session session) async {
    try {
      await _preferences.setString(
        _sessionStorageKey,
        jsonEncode(session.toJson()),
      );
    } catch (_) {
      // Session storage is best-effort; gameplay remains available locally.
    }
  }

  static Future<void> _clearSession() async {
    try {
      await _preferences.remove(_sessionStorageKey);
    } catch (_) {
      // A stale local value is harmless and can be retried on next launch.
    }
  }

  static Future<void> _initializePlayerSession() async {
    _attachSessionPersistence();

    final savedSession = await _preferences.getString(_sessionStorageKey);
    if (savedSession != null && savedSession.isNotEmpty) {
      try {
        // The standalone SupabaseClient does not restore Flutter sessions for
        // us, so explicitly recover the saved UQI session before creating a
        // new anonymous identity.
        await _supabase.auth.recoverSession(savedSession);
      } on FormatException {
        await _clearSession();
      }
    }

    if (_supabase.auth.currentUser == null) {
      await client.ensurePlayerSession();
    }

    final activeSession = _supabase.auth.currentSession;
    if (activeSession != null) {
      await _saveSession(activeSession);
    }
  }

  static Future<void> ensureReady() async {
    try {
      await (_session ??= _initializePlayerSession());
    } catch (_) {
      // A temporary network/auth failure must not poison the session future.
      // The saved session remains available for the next retry.
      _session = null;
      rethrow;
    }
  }

  static Future<List<UqiWorldSummary>> worlds() async {
    await ensureReady();
    return client.getWorlds(gameCode: gameCode);
  }

  static Future<List<UqiStageSummary>> stages(int worldNumber) async {
    await ensureReady();
    return client.getWorldStages(
      gameCode: gameCode,
      worldNumber: worldNumber,
    );
  }

  static Future<UqiStageBundle> stage(int stageNumber) async {
    await ensureReady();
    return client.getStage(
      gameCode: gameCode,
      stageNumber: stageNumber,
      language: 'ar',
    );
  }

  static Future<UqiAnswerResult> answer({
    required String ticketId,
    String? answer,
    int? optionOrder,
    int? responseMs,
  }) async {
    await ensureReady();
    return client.submitAnswer(
      ticketId: ticketId,
      answer: answer,
      optionOrder: optionOrder,
      responseMs: responseMs,
    );
  }

  static Future<UqiHintResult> hint({
    required String ticketId,
    required int hintOrder,
  }) async {
    await ensureReady();
    return client.getHint(ticketId: ticketId, hintOrder: hintOrder);
  }
}
