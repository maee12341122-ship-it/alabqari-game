import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uqi_flutter/uqi_client.dart';

/// Optional UQI connection for new stages 1001–5000.
/// The game's own Supabase client and local progress store remain unchanged.
class UqiGameService {
  UqiGameService._();

  static const gameCode = 'little_genius';
  static const _url = 'https://tvcxlktwbfcprbiyvink.supabase.co';
  static const _publishableKey = 'sb_publishable_cqPrRDVATeYXdu57-hIV1Q_b5Tw3usy';

  static final SupabaseClient _supabase =
      SupabaseClient(_url, _publishableKey);
  static final UqiClient client = UqiClient(supabase: _supabase);

  static Future<void>? _session;

  static Future<void> ensureReady() async {
    try {
      await (_session ??= client.ensurePlayerSession());
    } catch (_) {
      // A temporary network/auth failure must not poison the session future.
      // Let the next request retry the UQI guest sign-in.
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
