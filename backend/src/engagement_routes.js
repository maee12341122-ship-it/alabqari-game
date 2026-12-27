import express from 'express';
import { createVerify, randomBytes } from 'node:crypto';
import { rateLimit } from 'express-rate-limit';
import { z } from 'zod';
import { mondayOfWeek, utcDate } from './engagement_calendar.js';
import { isRegistrationOpen, isTournamentRoundPlayable, rankTournamentParticipants } from './tournament_rules.js';

const claimTaskSchema = z.object({
  playerId: z.string().uuid(),
  progressId: z.string().uuid(),
}).strict();

const unlockHintSchema = z.object({
  playerId: z.string().uuid(),
  levelId: z.string().uuid(),
  hintIndex: z.literal(3),
}).strict();

const purchaseSchema = z.object({
  playerId: z.string().uuid(),
  productId: z.string().uuid(),
}).strict();

const equipSchema = z.object({
  playerId: z.string().uuid(),
  productId: z.string().uuid(),
}).strict();

const friendCreateSchema = z.object({
  playerId: z.string().uuid(),
  levelId: z.string().uuid(),
}).strict();

const friendJoinSchema = z.object({
  playerId: z.string().uuid(),
  inviteCode: z.string().trim().min(6).max(16).regex(/^[A-Z0-9]+$/i),
}).strict();

const adminPlayerStatusSchema = z.object({
  playerId: z.string().uuid(),
  isActive: z.boolean(),
  reason: z.string().trim().min(3).max(250),
}).strict();

const pushDeviceRegisterSchema = z.object({
  playerId: z.string().uuid(),
  deviceId: z.string().uuid(),
  token: z.string().trim().min(20).max(4096),
  platform: z.enum(['android', 'web']),
}).strict();

const pushDeviceUnregisterSchema = z.object({
  playerId: z.string().uuid(),
  deviceId: z.string().uuid(),
  token: z.string().trim().min(20).max(4096),
}).strict();

const pushDeviceFidRegisterSchema = z.object({
  playerId: z.string().uuid(),
  deviceId: z.string().uuid(),
  fid: z.string().trim().min(10).max(256),
  platform: z.enum(['android', 'web']),
}).strict();

const pushDeviceFidUnregisterSchema = z.object({
  playerId: z.string().uuid(),
  deviceId: z.string().uuid(),
  fid: z.string().trim().min(10).max(256),
}).strict();



let admobVerifierKeyCache = { expiresAt: 0, keys: new Map() };

async function getAdMobVerifierKey(keyId) {
  const key = String(keyId);
  const isExpired = Date.now() >= admobVerifierKeyCache.expiresAt;
  const isUnknown = !admobVerifierKeyCache.keys.has(key);
  if (isExpired || isUnknown) {
    const response = await fetch(
      'https://gstatic.com/admob/reward/verifier-keys.json',
      { signal: AbortSignal.timeout(10_000) },
    );
    if (!response.ok) throw new Error('admob_verifier_keys_unavailable');
    const payload = await response.json();
    const keys = new Map((payload.keys ?? []).map((item) => [String(item.keyId), item.pem]));
    if (keys.size === 0) throw new Error('admob_verifier_keys_empty');
    admobVerifierKeyCache = {
      expiresAt: Date.now() + 23 * 60 * 60 * 1000,
      keys,
    };
  }
  return admobVerifierKeyCache.keys.get(key) ?? null;
}

export async function verifyAdMobSsvQuery(rawQuery) {
  const signatureMarker = rawQuery.indexOf('&signature=');
  if (signatureMarker < 1) return false;
  const signedQuery = rawQuery.slice(0, signatureMarker);
  const params = new URLSearchParams(rawQuery);
  const signature = params.get('signature');
  const keyId = params.get('key_id');
  if (!signature || !keyId || params.getAll('signature').length !== 1 ||
      params.getAll('key_id').length !== 1) return false;

  const publicKey = await getAdMobVerifierKey(keyId);
  if (!publicKey) return false;

  const verifier = createVerify('sha256');
  verifier.update(Buffer.from(signedQuery, 'utf8'));
  verifier.end();
  const signatureBytes = Buffer.from(
    signature.replace(/-/g, '+').replace(/_/g, '/'),
    'base64',
  );
  return verifier.verify(publicKey, signatureBytes);
}

export function createEngagementRouter({ supabase, requireUser, ownedPlayer }) {
  const router = express.Router();
  const actionLimiter = rateLimit({
    windowMs: 60_000,
    limit: 20,
    standardHeaders: 'draft-8',
    legacyHeaders: false,
  });

  router.get('/engagement/:playerId', requireUser, async (req, res, next) => {
    try {
      const playerId = z.string().uuid().safeParse(req.params.playerId);
      if (!playerId.success) return res.status(400).json({ error: 'invalid_player_id' });
      if (!(await ownedPlayer(req.user.id, playerId.data))) return res.status(403).json({ error: 'player_not_owned' });

      const today = utcDate();
      const weekStart = mondayOfWeek(today);
      const now = new Date();
      const monthStart = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), 1));
      const monthEnd = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth() + 1, 1));
      const seasonKey = `season-${monthStart.toISOString().slice(0, 7)}`;
      const { error: seasonCreateError } = await supabase.from('leaderboard_seasons').upsert({
        season_key: seasonKey,
        title_ar: `موسم ${monthStart.getUTCFullYear()} / ${String(monthStart.getUTCMonth() + 1).padStart(2, '0')}`,
        starts_at: monthStart.toISOString(),
        ends_at: monthEnd.toISOString(),
        status: 'active',
      }, { onConflict: 'season_key', ignoreDuplicates: true });
      if (seasonCreateError) throw seasonCreateError;

      const [
        seasonResult,
        challengeResult,
        taskResult,
        progressResult,
        productResult,
        settingsResult,
        levelCatalogResult,
        rewardResult,
      ] = await Promise.all([
        supabase.from('leaderboard_seasons')
          .select('id,season_key,title_ar,starts_at,ends_at')
          .eq('season_key', seasonKey).maybeSingle(),
        supabase.from('daily_challenges')
          .select('id,challenge_date,title_ar,reward_coins,level_id,mode_id')
          .eq('challenge_date', today).eq('status', 'published')
          .order('mode_id', { ascending: true }).limit(1).maybeSingle(),
        supabase.from('task_definitions')
          .select('id,task_key,title_ar,description_ar,period,target_count,reward_coins,reward_xp')
          .eq('status', 'published').order('period').order('task_key'),
        supabase.from('player_task_progress')
          .select('id,task_id,period_start,progress_count,completed_at,claimed_at')
          .eq('player_id', playerId.data),
        supabase.from('store_products')
          .select('id,product_key,title_ar,description_ar,grants')
          .eq('is_active', true).eq('product_type', 'cosmetic').order('product_key'),
        supabase.from('player_settings')
          .select('active_cosmetic_key,active_cosmetics')
          .eq('player_id', playerId.data).maybeSingle(),
        supabase.from('game_levels')
          .select('id,mode_id,level_number,title_ar,difficulty,content_version,game_modes!inner(status,game_worlds!inner(status)),level_content!inner(content)')
          .eq('status', 'published')
          .eq('game_modes.status', 'published')
          .eq('game_modes.game_worlds.status', 'published')
          .order('level_number').order('id').limit(1000),
        supabase.rpc('get_world_pair_reward_status', {
          p_parent_user_id: req.user.id,
          p_player_id: playerId.data,
        }),
      ]);
      for (const result of [seasonResult, challengeResult, taskResult, progressResult, productResult, settingsResult, levelCatalogResult, rewardResult]) {
        if (result.error) throw result.error;
      }

      let challengeData = challengeResult.data;
      if (!challengeData && (levelCatalogResult.data ?? []).length > 0) {
        const candidates = levelCatalogResult.data;
        const dayNumber = Math.floor(Date.parse(`${today}T00:00:00.000Z`) / 86_400_000);
        const candidate = candidates[((dayNumber % candidates.length) + candidates.length) % candidates.length];
        const { data: createdChallenge, error: createChallengeError } = await supabase
          .from('daily_challenges')
          .upsert({
            challenge_date: today,
            mode_id: candidate.mode_id,
            level_id: candidate.id,
            title_ar: 'تحدي العبقري اليومي',
            rules: { rule: 'complete_level', score_weight: 1 },
            reward_coins: 25,
            status: 'published',
          }, { onConflict: 'challenge_date,mode_id', ignoreDuplicates: true })
          .select('id,challenge_date,title_ar,reward_coins,level_id,mode_id')
          .maybeSingle();
        if (createChallengeError) throw createChallengeError;
        challengeData = createdChallenge;
        if (!challengeData) {
          const { data: fallbackChallenge, error: fallbackError } = await supabase
            .from('daily_challenges')
            .select('id,challenge_date,title_ar,reward_coins,level_id,mode_id')
            .eq('challenge_date', today).eq('status', 'published')
            .order('mode_id', { ascending: true }).limit(1).maybeSingle();
          if (fallbackError) throw fallbackError;
          challengeData = fallbackChallenge;
        }
      }

      let challenge = null;
      if (challengeData?.level_id) {
        const [
          { data: level, error: levelError },
          { data: content, error: contentError },
          { data: challengeResultRow, error: playerChallengeError },
        ] = await Promise.all([
          supabase.from('game_levels')
            .select('id,level_number,title_ar,difficulty,content_version')
            .eq('id', challengeData.level_id).eq('status', 'published').maybeSingle(),
          supabase.from('level_content')
            .select('content').eq('level_id', challengeData.level_id).maybeSingle(),
          supabase.from('challenge_results')
            .select('score,completed_at,validation_status')
            .eq('challenge_id', challengeData.id)
            .eq('player_id', playerId.data)
            .eq('validation_status', 'accepted')
            .maybeSingle(),
        ]);
        if (levelError) throw levelError;
        if (contentError) throw contentError;
        if (playerChallengeError) throw playerChallengeError;
        if (level && content?.content) {
          challenge = {
            ...challengeData,
            completed: Boolean(challengeResultRow?.completed_at),
            score: challengeResultRow?.score ?? null,
            completedAt: challengeResultRow?.completed_at ?? null,
            level: {
              id: level.id,
              number: level.level_number,
              title: level.title_ar,
              difficulty: level.difficulty,
              contentVersion: level.content_version,
              content: content.content,
            },
          };
        }
      }

      const definitions = taskResult.data ?? [];
      const rows = progressResult.data ?? [];
      const tasks = definitions.map((definition) => {
        const periodStart = definition.period === 'daily' ? today : weekStart;
        const progress = rows.find((row) =>
          row.task_id === definition.id && row.period_start === periodStart);
        return {
          ...definition,
          progressId: progress?.id ?? null,
          periodStart,
          progressCount: progress?.progress_count ?? 0,
          completed: Boolean(progress?.completed_at),
          claimed: Boolean(progress?.claimed_at),
        };
      });

      let leaderboard = [];
      let playerRank = null;
      if (seasonResult.data?.id) {
        const { data: scoreRows, error: scoreError } = await supabase
          .from('season_player_scores')
          .select('player_id,score_points,completed_levels,updated_at')
          .eq('season_id', seasonResult.data.id)
          .order('score_points', { ascending: false })
          .order('updated_at', { ascending: true })
          .limit(50);
        if (scoreError) throw scoreError;
        leaderboard = (scoreRows ?? []).map((row, index) => ({
          rank: index + 1,
          playerId: row.player_id,
          displayName: `لاعب ${index + 1}`,
          score: row.score_points,
          completedLevels: row.completed_levels,
          isCurrentPlayer: row.player_id === playerId.data,
        }));
        const current = leaderboard.find((row) => row.isCurrentPlayer);
        playerRank = current?.rank ?? null;
        if (playerRank == null) {
          const { data: ownScore, error: ownScoreError } = await supabase
            .from('season_player_scores')
            .select('score_points')
            .eq('season_id', seasonResult.data.id)
            .eq('player_id', playerId.data)
            .maybeSingle();
          if (ownScoreError) throw ownScoreError;
          if (ownScore) {
            const { count, error: rankError } = await supabase
              .from('season_player_scores')
              .select('player_id', { count: 'exact', head: true })
              .eq('season_id', seasonResult.data.id)
              .gt('score_points', ownScore.score_points);
            if (rankError) throw rankError;
            playerRank = (count ?? 0) + 1;
          }
        }
      }

      const publishedLevels = (levelCatalogResult.data ?? []).map((row) => ({
        id: row.id,
        number: row.level_number,
        title: row.title_ar,
        difficulty: row.difficulty,
        contentVersion: row.content_version,
        content: row.level_content?.content ?? {},
      }));

      const { data: ownedCosmetics, error: ownedError } = await supabase
        .from('player_cosmetics').select('product_id').eq('player_id', playerId.data);
      if (ownedError) throw ownedError;

      res.json({
        ok: true,
        date: today,
        season: seasonResult.data ?? null,
        challenge,
        tasks,
        leaderboard,
        playerRank,
        products: productResult.data ?? [],
        activeCosmeticKey: settingsResult.data?.active_cosmetic_key ?? null,
        activeCosmetics: settingsResult.data?.active_cosmetics ?? {},
        worldPairRewards: rewardResult.data ?? [],
        publishedLevels,
        ownedProductIds: (ownedCosmetics ?? []).map((row) => row.product_id),
      });
    } catch (error) {
      next(error);
    }
  });

  router.post('/ads/reward-session', actionLimiter, requireUser, async (req, res, next) => {
    try {
      const parsed = z.object({
        playerId: z.string().uuid(),
        levelId: z.string().uuid(),
      }).strict().safeParse(req.body);
      if (!parsed.success) return res.status(400).json({ error: 'invalid_request' });
      const { playerId, levelId } = parsed.data;
      if (!(await ownedPlayer(req.user.id, playerId))) return res.status(403).json({ error: 'player_not_owned' });

      const { data: profile, error: profileError } = await supabase
        .from('player_profiles').select('player_kind,age_band').eq('id', playerId).maybeSingle();
      if (profileError) throw profileError;
      if (profile?.player_kind !== 'adult' || profile?.age_band !== 'adult') {
        return res.status(403).json({ error: 'ads_disabled_for_child_profiles' });
      }

      const configuredUnit = process.env.ADMOB_REWARDED_AD_UNIT_ID ?? '';
      const expectedAdUnit = configuredUnit.split('/').at(-1);
      if (!expectedAdUnit || !/^[0-9]+$/.test(expectedAdUnit)) {
        return res.status(503).json({ error: 'rewarded_ad_unit_not_configured' });
      }

      const { data: level, error: levelError } = await supabase
        .from('game_levels')
        .select('id')
        .eq('id', levelId).eq('status', 'published').maybeSingle();
      if (levelError) throw levelError;
      if (!level) return res.status(404).json({ error: 'published_level_not_found' });

      const { data: session, error } = await supabase.from('ad_reward_sessions')
        .insert({
          parent_user_id: req.user.id,
          player_id: playerId,
          level_id: levelId,
          reward_kind: 'hint_two',
          expected_ad_unit: expectedAdUnit,
        })
        .select('id,expires_at')
        .single();
      if (error) throw error;
      res.status(201).json({ ok: true, sessionId: session.id, expiresAt: session.expires_at });
    } catch (error) {
      next(error);
    }
  });

  router.get('/ads/reward-session/:playerId/:sessionId', requireUser, async (req, res, next) => {
    try {
      const playerId = z.string().uuid().safeParse(req.params.playerId);
      const sessionId = z.string().uuid().safeParse(req.params.sessionId);
      if (!playerId.success || !sessionId.success) return res.status(400).json({ error: 'invalid_request' });
      if (!(await ownedPlayer(req.user.id, playerId.data))) return res.status(403).json({ error: 'player_not_owned' });
      const { data, error } = await supabase.from('ad_reward_sessions')
        .select('id,status,expires_at')
        .eq('id', sessionId.data)
        .eq('player_id', playerId.data)
        .eq('parent_user_id', req.user.id)
        .maybeSingle();
      if (error) throw error;
      if (!data) return res.status(404).json({ error: 'ad_reward_session_not_found' });
      res.json({ ok: true, rewarded: data.status === 'rewarded', status: data.status });
    } catch (error) {
      next(error);
    }
  });

  // Public callback. The signed raw query is verified against Google's rotating
  // ECDSA keys before the session can be marked rewarded.
  router.get('/ads/ssv', async (req, res) => {
    try {
      const rawQuery = (req.originalUrl.split('?')[1] ?? '');
      if (!(await verifyAdMobSsvQuery(rawQuery))) return res.sendStatus(401);
      const params = new URLSearchParams(rawQuery);
      const sessionId = params.get('custom_data');
      const transactionId = params.get('transaction_id');
      const adUnit = params.get('ad_unit');
      const rewardItem = params.get('reward_item');
      const rewardAmount = Number(params.get('reward_amount'));
      const timestamp = Number(params.get('timestamp'));
      if (!sessionId || !z.string().uuid().safeParse(sessionId).success ||
          !transactionId || transactionId.length > 180 ||
          rewardItem !== 'hint_two' || rewardAmount !== 1 ||
          !Number.isFinite(timestamp) ||
          timestamp > Date.now() + 5 * 60 * 1000 ||
          Date.now() - timestamp > 24 * 60 * 60 * 1000) {
        return res.sendStatus(400);
      }

      const { data: session, error: sessionError } = await supabase
        .from('ad_reward_sessions')
        .select('id,status,reward_kind,expected_ad_unit,expires_at,transaction_id')
        .eq('id', sessionId)
        .maybeSingle();
      if (sessionError) throw sessionError;
      if (!session || session.reward_kind !== 'hint_two' ||
          session.expected_ad_unit !== adUnit) return res.sendStatus(404);
      if (session.status === 'rewarded' && session.transaction_id === transactionId) {
        return res.sendStatus(200);
      }
      if (session.status !== 'pending' || new Date(session.expires_at).getTime() <= Date.now()) {
        return res.sendStatus(409);
      }

      const { data: updated, error: updateError } = await supabase
        .from('ad_reward_sessions')
        .update({
          status: 'rewarded',
          transaction_id: transactionId,
          rewarded_at: new Date().toISOString(),
        })
        .eq('id', sessionId)
        .eq('status', 'pending')
        .gt('expires_at', new Date().toISOString())
        .select('id')
        .maybeSingle();
      if (updateError) throw updateError;
      if (updated) return res.sendStatus(200);

      // A duplicate Google retry may race with the successful callback.
      const { data: current, error: currentError } = await supabase
        .from('ad_reward_sessions')
        .select('status,transaction_id')
        .eq('id', sessionId)
        .maybeSingle();
      if (currentError) throw currentError;
      return res.sendStatus(current?.status === 'rewarded' &&
        current.transaction_id === transactionId ? 200 : 409);
    } catch (error) {
      console.error('AdMob SSV verification failed:', error?.message ?? 'unknown_error');
      return res.sendStatus(500);
    }
  });

  router.get('/hints/:playerId/:levelId', requireUser, async (req, res, next) => {
    try {
      const playerId = z.string().uuid().safeParse(req.params.playerId);
      const levelId = z.string().uuid().safeParse(req.params.levelId);
      if (!playerId.success || !levelId.success) {
        return res.status(400).json({ error: 'invalid_hint_request' });
      }
      if (!(await ownedPlayer(req.user.id, playerId.data))) {
        return res.status(403).json({ error: 'player_not_owned' });
      }
      const [{ data, error }, { data: level, error: levelError }] = await Promise.all([
        supabase.from('level_hints')
          .select('hint_one,hint_two')
          .eq('level_id', levelId.data)
          .maybeSingle(),
        supabase.from('game_levels')
          .select('id')
          .eq('id', levelId.data)
          .eq('status', 'published')
          .maybeSingle(),
      ]);
      if (levelError) throw levelError;
      if (!level) return res.status(404).json({ error: 'published_level_not_found' });
      if (error) throw error;
      if (!data) return res.status(404).json({ error: 'hints_not_found' });
      res.json({ ok: true, hintOne: data.hint_one, hintTwo: data.hint_two });
    } catch (error) {
      next(error);
    }
  });

  router.post('/hints/unlock', actionLimiter, requireUser, async (req, res, next) => {
    try {
      const parsed = unlockHintSchema.safeParse(req.body);
      if (!parsed.success) return res.status(400).json({ error: 'invalid_request', details: parsed.error.flatten() });
      const { playerId, levelId, hintIndex } = parsed.data;
      if (!(await ownedPlayer(req.user.id, playerId))) return res.status(403).json({ error: 'player_not_owned' });
      const { data, error } = await supabase.rpc('unlock_level_hint_with_coins', {
        p_parent_user_id: req.user.id,
        p_player_id: playerId,
        p_level_id: levelId,
        p_hint_index: hintIndex,
        p_coin_cost: 40,
      });
      if (error) throw error;
      res.json({ ok: true, ...data });
    } catch (error) {
      next(error);
    }
  });

  router.post('/tasks/claim', actionLimiter, requireUser, async (req, res, next) => {
    try {
      const parsed = claimTaskSchema.safeParse(req.body);
      if (!parsed.success) return res.status(400).json({ error: 'invalid_request', details: parsed.error.flatten() });
      const { playerId, progressId } = parsed.data;
      if (!(await ownedPlayer(req.user.id, playerId))) return res.status(403).json({ error: 'player_not_owned' });
      const { data, error } = await supabase.rpc('claim_player_task', {
        p_parent_user_id: req.user.id,
        p_player_id: playerId,
        p_task_progress_id: progressId,
      });
      if (error) throw error;
      res.json({ ok: true, ...data });
    } catch (error) {
      next(error);
    }
  });

  router.get('/store/cosmetics/:playerId', requireUser, async (req, res, next) => {
    try {
      const playerId = z.string().uuid().safeParse(req.params.playerId);
      if (!playerId.success) return res.status(400).json({ error: 'invalid_player_id' });
      if (!(await ownedPlayer(req.user.id, playerId.data))) return res.status(403).json({ error: 'player_not_owned' });
      const [{ data: products, error: productsError }, { data: ownedRows, error: ownedError },
        { data: settings, error: settingsError }, { data: wallet, error: walletError }] = await Promise.all([
        supabase.from('store_products').select('id,product_key,title_ar,description_ar,grants')
          .eq('product_type', 'cosmetic').eq('is_active', true).order('product_key'),
        supabase.from('player_cosmetics').select('product_id').eq('player_id', playerId.data),
        supabase.from('player_settings').select('active_cosmetic_key,active_cosmetics')
          .eq('player_id', playerId.data).maybeSingle(),
        supabase.from('player_wallets').select('coins_balance').eq('player_id', playerId.data).maybeSingle(),
      ]);
      for (const result of [
        { error: productsError }, { error: ownedError }, { error: settingsError }, { error: walletError },
      ]) if (result.error) throw result.error;
      return res.json({
        ok: true,
        products: products ?? [],
        ownedProductIds: (ownedRows ?? []).map((row) => row.product_id),
        activeCosmeticKey: settings?.active_cosmetic_key ?? null,
        activeCosmetics: settings?.active_cosmetics ?? {},
        coinsBalance: Number(wallet?.coins_balance ?? 0),
      });
    } catch (error) { next(error); }
  });

  router.post('/store/purchase-cosmetic', actionLimiter, requireUser, async (req, res, next) => {
    try {
      const parsed = purchaseSchema.safeParse(req.body);
      if (!parsed.success) return res.status(400).json({ error: 'invalid_request', details: parsed.error.flatten() });
      const { playerId, productId } = parsed.data;
      if (!(await ownedPlayer(req.user.id, playerId))) return res.status(403).json({ error: 'player_not_owned' });
      const { data, error } = await supabase.rpc('purchase_player_cosmetic', {
        p_parent_user_id: req.user.id,
        p_player_id: playerId,
        p_product_id: productId,
      });
      if (error) throw error;
      res.json({ ok: true, ...data });
    } catch (error) {
      next(error);
    }
  });

  router.post('/store/equip-cosmetic', actionLimiter, requireUser, async (req, res, next) => {
    try {
      const parsed = equipSchema.safeParse(req.body);
      if (!parsed.success) return res.status(400).json({ error: 'invalid_request', details: parsed.error.flatten() });
      const { playerId, productId } = parsed.data;
      if (!(await ownedPlayer(req.user.id, playerId))) return res.status(403).json({ error: 'player_not_owned' });
      const { data, error } = await supabase.rpc('equip_player_cosmetic', {
        p_parent_user_id: req.user.id,
        p_player_id: playerId,
        p_product_id: productId,
      });
      if (error) throw error;
      res.json({ ok: true, ...data });
    } catch (error) {
      next(error);
    }
  });

  async function socialFeaturesAllowed(playerId) {
    const { data: profile, error: profileError } = await supabase
      .from('player_profiles')
      .select('player_kind')
      .eq('id', playerId)
      .maybeSingle();
    if (profileError) throw profileError;
    if (!profile) return false;
    if (profile.player_kind === 'adult') return true;
    const { data: settings, error: settingsError } = await supabase
      .from('parental_settings')
      .select('social_features_disabled')
      .eq('player_id', playerId)
      .maybeSingle();
    if (settingsError) throw settingsError;
    // Missing parental settings are treated as disabled, fail-closed.
    return settings?.social_features_disabled === false;
  }

  const tournamentJoinSchema = z.object({
    playerId: z.string().uuid(),
    tournamentId: z.string().uuid(),
  }).strict();

  router.post('/admin/players/status', actionLimiter, requireUser, async (req, res, next) => {
    try {
      const parsed = adminPlayerStatusSchema.safeParse(req.body);
      if (!parsed.success) return res.status(400).json({ error: 'invalid_request', details: parsed.error.flatten() });
      const { playerId, isActive, reason } = parsed.data;
      const { data, error } = await supabase.rpc('admin_set_player_active', {
        p_actor_user_id: req.user.id,
        p_player_id: playerId,
        p_is_active: isActive,
        p_reason: reason,
      });
      if (error) {
        if (error.code === '42501') return res.status(403).json({ error: 'admin_permission_required' });
        if (error.code === 'P0002') return res.status(404).json({ error: 'player_profile_not_found' });
        throw error;
      }
      res.json({ ok: true, ...(data ?? {}) });
    } catch (error) {
      next(error);
    }
  });

  router.get('/notifications/:playerId', requireUser, async (req, res, next) => {
    try {
      const playerId = z.string().uuid().safeParse(req.params.playerId);
      if (!playerId.success) return res.status(400).json({ error: 'invalid_player_id' });
      if (!(await ownedPlayer(req.user.id, playerId.data))) return res.status(403).json({ error: 'player_not_owned' });
      const { data, error } = await supabase.from('player_notifications')
        .select('id,title_ar,body_ar,image_url,created_at,read_at')
        .eq('player_id', playerId.data)
        .order('created_at', { ascending: false })
        .limit(100);
      if (error) throw error;
      res.json({ ok: true, notifications: data ?? [] });
    } catch (error) { next(error); }
  });

  router.post('/notifications/read', requireUser, async (req, res, next) => {
    try {
      const parsed = z.object({ playerId: z.string().uuid(), notificationId: z.string().uuid() }).strict().safeParse(req.body);
      if (!parsed.success) return res.status(400).json({ error: 'invalid_request' });
      if (!(await ownedPlayer(req.user.id, parsed.data.playerId))) return res.status(403).json({ error: 'player_not_owned' });
      const { data, error } = await supabase.from('player_notifications')
        .update({ read_at: new Date().toISOString() })
        .eq('id', parsed.data.notificationId)
        .eq('player_id', parsed.data.playerId)
        .is('read_at', null)
        .select('id,read_at').maybeSingle();
      if (error) throw error;
      res.json({ ok: true, updated: Boolean(data), notification: data ?? null });
    } catch (error) { next(error); }
  });

  router.get('/world-rewards/:playerId', requireUser, async (req, res, next) => {
    try {
      const playerId = z.string().uuid().safeParse(req.params.playerId);
      if (!playerId.success) return res.status(400).json({ error: 'invalid_player_id' });
      if (!(await ownedPlayer(req.user.id, playerId.data))) return res.status(403).json({ error: 'player_not_owned' });
      const { data, error } = await supabase.rpc('get_world_pair_reward_status', {
        p_parent_user_id: req.user.id,
        p_player_id: playerId.data,
      });
      if (error) throw error;
      return res.json({ ok: true, pairs: Array.isArray(data) ? data : [] });
    } catch (error) { next(error); }
  });

  router.post('/world-rewards/claim', actionLimiter, requireUser, async (req, res, next) => {
    try {
      const parsed = z.object({
        playerId: z.string().uuid(),
        pairNumber: z.number().int().min(1).max(5),
        requestId: z.string().uuid(),
      }).strict().safeParse(req.body);
      if (!parsed.success) return res.status(400).json({ error: 'invalid_request' });
      if (!(await ownedPlayer(req.user.id, parsed.data.playerId))) return res.status(403).json({ error: 'player_not_owned' });
      const { data, error } = await supabase.rpc('claim_world_pair_reward', {
        p_parent_user_id: req.user.id,
        p_player_id: parsed.data.playerId,
        p_pair_number: parsed.data.pairNumber,
        p_request_id: parsed.data.requestId,
      });
      if (error) throw error;
      res.json({ ok: true, ...data });
    } catch (error) { next(error); }
  });

  router.get('/tournaments/:playerId', requireUser, async (req, res, next) => {
    try {
      const playerId = z.string().uuid().safeParse(req.params.playerId);
      if (!playerId.success) return res.status(400).json({ error: 'invalid_player_id' });
      if (!(await ownedPlayer(req.user.id, playerId.data))) return res.status(403).json({ error: 'player_not_owned' });
      const now = new Date();
      const { data: tournaments, error: tournamentError } = await supabase
        .from('tournaments')
        .select('id,slug,title_ar,description_ar,status,registration_opens_at,registration_closes_at,starts_at,ends_at,max_participants')
        .in('status', ['published', 'active'])
        .gt('ends_at', now.toISOString())
        .order('starts_at', { ascending: true })
        .limit(30);
      if (tournamentError) throw tournamentError;
      const tournamentIds = (tournaments ?? []).map((row) => row.id);
      if (tournamentIds.length === 0) return res.json({ ok: true, tournaments: [] });

      const [roundResult, participantResult] = await Promise.all([
        supabase.from('tournament_rounds')
          .select('id,tournament_id,round_number,level_id,opens_at,closes_at,status,game_levels!inner(title_ar,level_number,difficulty)')
          .in('tournament_id', tournamentIds)
          .order('round_number', { ascending: true }),
        supabase.from('tournament_participants')
          .select('tournament_id,status,total_score,total_stars,rounds_completed,joined_at')
          .in('tournament_id', tournamentIds)
          .eq('player_id', playerId.data),
      ]);
      if (roundResult.error) throw roundResult.error;
      if (participantResult.error) throw participantResult.error;
      const rounds = roundResult.data ?? [];
      const ownByTournament = new Map((participantResult.data ?? []).map((row) => [row.tournament_id, row]));
      const result = [];
      for (const tournament of tournaments ?? []) {
        const tournamentRounds = rounds.filter((round) => round.tournament_id === tournament.id);
        const participant = ownByTournament.get(tournament.id) ?? null;
        const openRound = tournamentRounds.find((round) =>
          isTournamentRoundPlayable(round, tournament, now));
        const { data: rankingRows, error: rankingError } = await supabase
          .from('tournament_participants')
          .select('player_id,status,total_score,total_stars,rounds_completed,joined_at')
          .eq('tournament_id', tournament.id)
          .eq('status', 'active')
          .order('total_score', { ascending: false })
          .order('rounds_completed', { ascending: false })
          .order('total_stars', { ascending: false })
          .order('joined_at', { ascending: true })
          .limit(10);
        if (rankingError) throw rankingError;
        const leaderboard = rankTournamentParticipants(rankingRows ?? []).map((row) => ({
          rank: row.rank,
          score: row.score,
          roundsCompleted: row.roundsCompleted,
          stars: row.stars,
          isCurrentPlayer: row.playerId === playerId.data,
        }));
        result.push({
          id: tournament.id,
          slug: tournament.slug,
          title: tournament.title_ar,
          description: tournament.description_ar,
          status: tournament.status,
          startsAt: tournament.starts_at,
          endsAt: tournament.ends_at,
          registrationOpen: isRegistrationOpen(tournament, now),
          joined: participant?.status === 'active',
          participantStatus: participant?.status ?? null,
          totalScore: Number(participant?.total_score ?? 0),
          totalStars: Number(participant?.total_stars ?? 0),
          roundsCompleted: Number(participant?.rounds_completed ?? 0),
          rounds: tournamentRounds.map((round) => ({
            id: round.id,
            number: round.round_number,
            levelId: round.level_id,
            levelTitle: round.game_levels?.title_ar ?? 'جولة',
            levelNumber: round.game_levels?.level_number ?? 0,
            difficulty: round.game_levels?.difficulty ?? 'medium',
            status: round.status,
            opensAt: round.opens_at,
            closesAt: round.closes_at,
          })),
          currentRound: openRound ? {
            id: openRound.id,
            levelId: openRound.level_id,
            number: openRound.round_number,
            title: openRound.game_levels?.title_ar ?? 'جولة البطولة',
          } : null,
          leaderboard,
        });
      }
      res.json({ ok: true, tournaments: result });
    } catch (error) {
      next(error);
    }
  });

  router.post('/tournaments/join', actionLimiter, requireUser, async (req, res, next) => {
    try {
      const parsed = tournamentJoinSchema.safeParse(req.body);
      if (!parsed.success) return res.status(400).json({ error: 'invalid_request', details: parsed.error.flatten() });
      const { playerId, tournamentId } = parsed.data;
      if (!(await ownedPlayer(req.user.id, playerId))) return res.status(403).json({ error: 'player_not_owned' });
      if (!(await socialFeaturesAllowed(playerId))) {
        return res.status(403).json({ error: 'social_features_disabled_by_parent' });
      }
      const { data, error } = await supabase.rpc('join_tournament', {
        p_parent_user_id: req.user.id,
        p_player_id: playerId,
        p_tournament_id: tournamentId,
      });
      if (error) throw error;
      res.json({ ok: true, ...(data ?? {}) });
    } catch (error) {
      next(error);
    }
  });

  router.post('/friend-challenges/create', actionLimiter, requireUser, async (req, res, next) => {
    try {
      const parsed = friendCreateSchema.safeParse(req.body);
      if (!parsed.success) return res.status(400).json({ error: 'invalid_request', details: parsed.error.flatten() });
      const { playerId, levelId } = parsed.data;
      if (!(await ownedPlayer(req.user.id, playerId))) return res.status(403).json({ error: 'player_not_owned' });
      if (!(await socialFeaturesAllowed(playerId))) {
        return res.status(403).json({ error: 'social_features_disabled_by_parent' });
      }

      const { data: level, error: levelError } = await supabase.from('game_levels')
        .select('id,content_version')
        .eq('id', levelId).eq('status', 'published').maybeSingle();
      if (levelError) throw levelError;
      if (!level) return res.status(404).json({ error: 'published_level_not_found' });

      const inviteCode = randomBytes(6).toString('hex').toUpperCase();
      const { data, error } = await supabase.from('friend_challenges').insert({
        invite_code: inviteCode,
        creator_player_id: playerId,
        level_id: levelId,
        content_version: level.content_version,
        status: 'waiting',
        expires_at: new Date(Date.now() + 48 * 60 * 60 * 1000).toISOString(),
      }).select('id,invite_code,level_id,status,expires_at').single();
      if (error) throw error;
      res.status(201).json({ ok: true, challenge: data });
    } catch (error) {
      next(error);
    }
  });

  router.post('/friend-challenges/join', actionLimiter, requireUser, async (req, res, next) => {
    try {
      const parsed = friendJoinSchema.safeParse(req.body);
      if (!parsed.success) return res.status(400).json({ error: 'invalid_request', details: parsed.error.flatten() });
      const { playerId, inviteCode } = parsed.data;
      if (!(await ownedPlayer(req.user.id, playerId))) return res.status(403).json({ error: 'player_not_owned' });
      if (!(await socialFeaturesAllowed(playerId))) {
        return res.status(403).json({ error: 'social_features_disabled_by_parent' });
      }

      const { data: existing, error: findError } = await supabase.from('friend_challenges')
        .select('id,creator_player_id,status,expires_at')
        .eq('invite_code', inviteCode.toUpperCase())
        .maybeSingle();
      if (findError) throw findError;
      if (!existing || existing.status !== 'waiting' || new Date(existing.expires_at).getTime() <= Date.now()) {
        return res.status(404).json({ error: 'challenge_not_available' });
      }
      if (existing.creator_player_id === playerId) {
        return res.status(409).json({ error: 'cannot_join_own_challenge' });
      }

      const { data, error } = await supabase.from('friend_challenges')
        .update({ opponent_player_id: playerId, status: 'active' })
        .eq('id', existing.id).eq('status', 'waiting').is('opponent_player_id', null)
        .select('id,invite_code,level_id,status,expires_at,content_version').maybeSingle();
      if (error) throw error;
      if (!data) return res.status(409).json({ error: 'challenge_already_joined' });
      res.json({ ok: true, challenge: data });
    } catch (error) {
      next(error);
    }
  });

  router.get('/friend-challenges/:playerId', requireUser, async (req, res, next) => {
    try {
      const playerId = z.string().uuid().safeParse(req.params.playerId);
      if (!playerId.success) return res.status(400).json({ error: 'invalid_player_id' });
      if (!(await ownedPlayer(req.user.id, playerId.data))) return res.status(403).json({ error: 'player_not_owned' });
      const { data, error } = await supabase.from('friend_challenges')
        .select('id,invite_code,creator_player_id,opponent_player_id,level_id,content_version,status,creator_score,creator_stars,opponent_score,opponent_stars,expires_at,created_at,game_levels!inner(title_ar,level_number)')
        .or(`creator_player_id.eq.${playerId.data},opponent_player_id.eq.${playerId.data}`)
        .order('created_at', { ascending: false }).limit(30);
      if (error) throw error;
      const challenges = (data ?? []).map((row) => ({
        id: row.id,
        inviteCode: row.creator_player_id === playerId.data ? row.invite_code : null,
        isCreator: row.creator_player_id === playerId.data,
        levelId: row.level_id,
        levelTitle: row.game_levels?.title_ar ?? 'تحدي صديق',
        levelNumber: row.game_levels?.level_number ?? 0,
        status: (['waiting', 'active'].includes(row.status) && new Date(row.expires_at).getTime() <= Date.now())
          ? 'expired' : row.status,
        creatorScore: row.creator_score,
        creatorStars: row.creator_stars,
        opponentScore: row.opponent_score,
        opponentStars: row.opponent_stars,
        expiresAt: row.expires_at,
      }));
      res.json({ ok: true, challenges });
    } catch (error) {
      next(error);
    }
  });

  router.post('/devices/register', actionLimiter, requireUser, async (req, res, next) => {
    try {
      const parsed = pushDeviceRegisterSchema.safeParse(req.body);
      if (!parsed.success) return res.status(400).json({ error: 'invalid_push_device' });
      const { playerId, deviceId, token, platform } = parsed.data;
      if (!(await ownedPlayer(req.user.id, playerId))) {
        return res.status(403).json({ error: 'player_not_owned' });
      }
      const { data, error } = await supabase.rpc('register_player_push_device', {
        p_parent_user_id: req.user.id,
        p_player_id: playerId,
        p_device_id: deviceId,
        p_platform: platform,
        p_fcm_token: token,
      });
      if (error) {
        if (error.code === '42501') return res.status(403).json({ error: 'player_not_owned' });
        if (error.code === '22023') return res.status(400).json({ error: 'invalid_push_device' });
        throw error;
      }
      return res.status(200).json({ ok: true, registered: Boolean(data) });
    } catch (error) { next(error); }
  });

  router.post('/devices/register-fid', actionLimiter, requireUser, async (req, res, next) => {
    try {
      const parsed = pushDeviceFidRegisterSchema.safeParse(req.body);
      if (!parsed.success) return res.status(400).json({ error: 'invalid_push_device' });
      const { playerId, deviceId, fid, platform } = parsed.data;
      if (!(await ownedPlayer(req.user.id, playerId))) {
        return res.status(403).json({ error: 'player_not_owned' });
      }
      const { data, error } = await supabase.rpc('register_player_push_fid', {
        p_parent_user_id: req.user.id,
        p_player_id: playerId,
        p_device_id: deviceId,
        p_platform: platform,
        p_fcm_fid: fid,
      });
      if (error) {
        if (error.code === '42501') return res.status(403).json({ error: 'player_not_owned' });
        if (error.code === '22023') return res.status(400).json({ error: 'invalid_push_device' });
        throw error;
      }
      return res.status(200).json({ ok: true, registered: Boolean(data) });
    } catch (error) { next(error); }
  });

  router.post('/devices/unregister-fid', actionLimiter, requireUser, async (req, res, next) => {
    try {
      const parsed = pushDeviceFidUnregisterSchema.safeParse(req.body);
      if (!parsed.success) return res.status(400).json({ error: 'invalid_push_device' });
      const { playerId, deviceId, fid } = parsed.data;
      if (!(await ownedPlayer(req.user.id, playerId))) {
        return res.status(403).json({ error: 'player_not_owned' });
      }
      const { data, error } = await supabase.rpc('unregister_player_push_fid', {
        p_parent_user_id: req.user.id,
        p_player_id: playerId,
        p_device_id: deviceId,
        p_fcm_fid: fid,
      });
      if (error) {
        if (error.code === '42501') return res.status(403).json({ error: 'player_not_owned' });
        throw error;
      }
      return res.json({ ok: true, unregistered: data === true });
    } catch (error) { next(error); }
  });

  router.post('/devices/unregister', actionLimiter, requireUser, async (req, res, next) => {
    try {
      const parsed = pushDeviceUnregisterSchema.safeParse(req.body);
      if (!parsed.success) return res.status(400).json({ error: 'invalid_push_device' });
      const { playerId, deviceId, token } = parsed.data;
      if (!(await ownedPlayer(req.user.id, playerId))) {
        return res.status(403).json({ error: 'player_not_owned' });
      }
      const { data, error } = await supabase.rpc('unregister_player_push_device', {
        p_parent_user_id: req.user.id,
        p_player_id: playerId,
        p_device_id: deviceId,
        p_fcm_token: token,
      });
      if (error) {
        if (error.code === '42501') return res.status(403).json({ error: 'player_not_owned' });
        throw error;
      }
      return res.json({ ok: true, unregistered: data === true });
    } catch (error) { next(error); }
  });

  return router;
}
