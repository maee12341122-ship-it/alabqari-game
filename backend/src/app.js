import express from 'express';
import helmet from 'helmet';
import { rateLimit } from 'express-rate-limit';
import { z } from 'zod';
import { evaluateLevel } from './evaluate.js';
import { createEngagementRouter } from './engagement_routes.js';
import { isTournamentRoundPlayable } from './tournament_rules.js';

const startSchema = z.object({
  playerId: z.string().uuid(),
  levelId: z.string().uuid(),
  friendChallengeId: z.string().uuid().optional(),
  dailyChallengeId: z.string().uuid().optional(),
  tournamentRoundId: z.string().uuid().optional(),
}).refine((value) => [value.friendChallengeId, value.dailyChallengeId, value.tournamentRoundId].filter(Boolean).length <= 1);

const failedAttemptSchema = z.object({
  requestId: z.string().uuid(),
  playerId: z.string().uuid(),
  levelId: z.string().uuid(),
  occurredAt: z.string().datetime({ offset: true }).optional(),
}).strict();

const submitSchema = z.object({
  attemptId: z.string().uuid(),
  answer: z.string().max(100).optional(),
  path: z.array(z.number().int().min(0).max(80)).min(2).max(81).optional(),
  differences: z.array(z.number().int().min(0).max(15)).min(2).max(4).optional(),
  code: z.string().regex(/^\d{4}$/).optional(),
  order: z.array(z.string().min(1).max(100)).min(3).max(6).optional(),
  matches: z.array(z.object({
    left: z.string().min(1).max(100),
    right: z.string().min(1).max(100),
  }).strict()).min(3).max(6).optional(),
  matchedPairs: z.number().int().min(0).max(100).optional(),
  mistakes: z.number().int().min(0).max(500).optional(),
}).strict();

const claimSchema = z.object({
  playerId: z.string().uuid(),
  claimId: z.string().uuid(),
  progress: z.array(z.object({
    level_id: z.string().uuid(),
    best_score: z.number().int().min(0).max(1000000),
    best_stars: z.number().int().min(0).max(3),
    completed: z.boolean(),
    content_version: z.number().int().min(1),
  }).strict()).max(1000),
}).strict();

function bearerToken(req) {
  const header = req.headers.authorization ?? '';
  const match = /^Bearer\s+(.+)$/i.exec(header);
  return match?.[1] ?? null;
}

// The token signature and user identity are validated by Supabase auth.getUser
// before these claims are consumed. This helper only extracts auth_time for
// the recent-authentication gate on destructive account deletion.
function tokenAuthTime(token) {
  try {
    const payload = token.split('.')[1];
    if (!payload) return null;
    const claims = JSON.parse(Buffer.from(payload, 'base64url').toString('utf8'));
    const value = Number(claims.auth_time);
    return Number.isFinite(value) ? value : null;
  } catch {
    return null;
  }
}

export function createApp({ supabase, allowedOrigins = [] }) {
  if (!supabase) throw new Error('A Supabase service client is required.');
  const app = express();
  app.disable('x-powered-by');
  app.set('trust proxy', 1);
  app.use(helmet({ crossOriginResourcePolicy: { policy: 'cross-origin' } }));
  app.use((req, res, next) => {
    const origin = req.headers.origin;
    if (origin && (allowedOrigins.includes('*') || allowedOrigins.includes(origin))) {
      res.setHeader('Access-Control-Allow-Origin', allowedOrigins.includes('*') ? '*' : origin);
      res.setHeader('Vary', 'Origin');
      res.setHeader('Access-Control-Allow-Headers', 'Authorization, Content-Type');
      res.setHeader('Access-Control-Allow-Methods', 'GET, POST, DELETE, OPTIONS');
    }
    if (req.method === 'OPTIONS') return res.sendStatus(204);
    next();
  });
  app.use(express.json({ limit: '512kb', strict: true }));

  const generalLimiter = rateLimit({ windowMs: 60_000, limit: 120, standardHeaders: 'draft-8', legacyHeaders: false });
  const actionLimiter = rateLimit({ windowMs: 60_000, limit: 30, standardHeaders: 'draft-8', legacyHeaders: false });
  const accountDeletionLimiter = rateLimit({ windowMs: 15 * 60_000, limit: 3, standardHeaders: 'draft-8', legacyHeaders: false });
  app.use('/api/', generalLimiter);

  async function requireUser(req, res, next) {
    const token = bearerToken(req);
    if (!token) return res.status(401).json({ error: 'authentication_required' });
    try {
      const { data, error } = await supabase.auth.getUser(token);
      if (error || !data?.user) return res.status(401).json({ error: 'invalid_or_expired_token' });
      req.user = data.user;
      req.authTime = tokenAuthTime(token);
      next();
    } catch {
      res.status(401).json({ error: 'invalid_or_expired_token' });
    }
  }

  async function ownedPlayer(userId, playerId) {
    const { data, error } = await supabase
      .from('player_profiles')
      .select('id,parent_user_id,is_active,player_kind')
      .eq('id', playerId)
      .eq('parent_user_id', userId)
      .eq('is_active', true)
      .maybeSingle();
    if (error) throw error;
    return data;
  }

  async function requireAdminActor(userId, allowedRoles = ['owner', 'admin']) {
    const { data, error } = await supabase
      .from('admin_members')
      .select('role,is_active')
      .eq('user_id', userId)
      .eq('is_active', true)
      .maybeSingle();
    if (error) throw error;
    if (!data || !allowedRoles.includes(data.role)) return null;
    return data;
  }

  const adminWalletAdjustSchema = z.object({
    playerId: z.string().uuid(),
    currency: z.enum(['coins', 'gems', 'xp']),
    amount: z.number().int().min(-1_000_000).max(1_000_000).refine((value) => value !== 0),
    reason: z.string().trim().min(3).max(250),
    requestId: z.string().uuid(),
  }).strict();
  const adminNotificationSchema = z.object({
    title: z.string().trim().min(1).max(100),
    body: z.string().trim().min(1).max(1000),
    audience: z.enum(['all_active', 'selected']),
    selectedPlayerIds: z.array(z.string().uuid()).max(1000).default([]),
    scheduledAt: z.string().datetime({ offset: true }).optional(),
    imageUrl: z.string().url().max(2048).startsWith('https://').nullable().optional(),
    requestId: z.string().uuid(),
  }).strict().refine((value) => value.audience !== 'selected' || value.selectedPlayerIds.length > 0);
  const adminLeaderboardSeasonSchema = z.object({
    seasonKey: z.string().trim().regex(/^[a-z0-9][a-z0-9_-]{2,59}$/),
    titleAr: z.string().trim().min(2).max(120),
    startsAt: z.string().datetime({ offset: true }),
    endsAt: z.string().datetime({ offset: true }),
    status: z.enum(['draft', 'active', 'completed']),
    requestId: z.string().uuid(),
  }).strict().refine((value) => Date.parse(value.endsAt) > Date.parse(value.startsAt));
  const playerIdSchema = z.string().uuid();
  const notificationReadSchema = z.object({ playerId: playerIdSchema, notificationId: playerIdSchema }).strict();
  const rewardClaimSchema = z.object({
    playerId: playerIdSchema,
    pairNumber: z.number().int().min(1).max(5),
    requestId: playerIdSchema,
  }).strict();
  const cosmeticPlayerSchema = z.object({ playerId: playerIdSchema }).strict();
  const cosmeticMutationSchema = z.object({
    playerId: playerIdSchema,
    productId: playerIdSchema,
  }).strict();

  app.get('/api/v1/health', (_req, res) => res.json({ ok: true, service: 'alabqari-api', version: '1.0.0' }));

  // Self-service account deletion. The caller must own a verified email
  // session. The final active platform owner cannot delete their account
  // until ownership has been transferred to another active owner.
  app.delete('/api/v1/account', accountDeletionLimiter, requireUser, async (req, res, next) => {
    try {
      if (!req.user.email_confirmed_at) {
        return res.status(403).json({ error: 'email_verification_required' });
      }
      const nowSeconds = Math.floor(Date.now() / 1000);
      if (req.authTime == null || req.authTime > nowSeconds + 60 || nowSeconds - req.authTime > 10 * 60) {
        return res.status(401).json({ error: 'recent_authentication_required' });
      }

      const { data: membership, error: membershipError } = await supabase
        .from('admin_members')
        .select('role,is_active')
        .eq('user_id', req.user.id)
        .maybeSingle();
      if (membershipError) throw membershipError;

      if (membership?.role === 'owner' && membership.is_active) {
        const { count, error: ownerCountError } = await supabase
          .from('admin_members')
          .select('user_id', { count: 'exact', head: true })
          .eq('role', 'owner')
          .eq('is_active', true);
        if (ownerCountError) throw ownerCountError;
        if (count == null) throw new Error('active_owner_count_unavailable');
        if (count <= 1) {
          return res.status(409).json({ error: 'transfer_owner_role_before_deleting_account' });
        }
      }

      const { error: auditError } = await supabase.from('admin_audit_logs').insert({
        actor_user_id: req.user.id,
        action: 'account.self_delete_requested',
        entity_type: 'auth_user',
        entity_id: req.user.id,
        details: { source: 'self_service' },
      });
      if (auditError) throw auditError;

      const { error: deleteError } = await supabase.auth.admin.deleteUser(req.user.id);
      if (deleteError) throw deleteError;
      return res.status(204).end();
    } catch (error) {
      next(error);
    }
  });

  app.post('/api/v1/attempts/start', actionLimiter, requireUser, async (req, res, next) => {
    try {
      const parsed = startSchema.safeParse(req.body);
      if (!parsed.success) return res.status(400).json({ error: 'invalid_request', details: parsed.error.flatten() });
      const { playerId, levelId, friendChallengeId, dailyChallengeId, tournamentRoundId } = parsed.data;
      const player = await ownedPlayer(req.user.id, playerId);
      if (!player) return res.status(403).json({ error: 'player_not_owned' });

      const { data: level, error: levelError } = await supabase
        .from('game_levels')
        .select('id,status,content_version,game_modes!inner(status,world_id,game_worlds!inner(status))')
        .eq('id', levelId)
        .eq('status', 'published')
        .eq('game_modes.status', 'published')
        .eq('game_modes.game_worlds.status', 'published')
        .maybeSingle();
      if (levelError) throw levelError;
      if (!level) return res.status(404).json({ error: 'published_level_not_found' });

      const { data: cooldown, error: cooldownError } = await supabase.rpc(
        'get_level_attempt_cooldown',
        { p_player_id: playerId, p_level_id: levelId },
      );
      if (cooldownError) throw cooldownError;
      const cooldownSeconds = Math.max(0, Number(cooldown?.cooldown_seconds ?? 0));
      if (cooldownSeconds > 0) {
        return res.status(429).json({
          error: 'level_cooldown_active',
          cooldown_seconds: cooldownSeconds,
          cooldown_until: cooldown?.cooldown_until ?? null,
        });
      }

      if (friendChallengeId) {
        const { data: challenge, error: challengeError } = await supabase
          .from('friend_challenges')
          .select('id,creator_player_id,opponent_player_id,level_id,content_version,scope,world_id,status,expires_at')
          .eq('id', friendChallengeId)
          .maybeSingle();
        if (challengeError) throw challengeError;
        const gameMode = Array.isArray(level.game_modes) ? level.game_modes[0] : level.game_modes;
        const challengeTargetMatches = challenge?.scope === 'world'
          ? challenge.world_id === gameMode?.world_id
          : challenge?.level_id === levelId && challenge?.content_version === level.content_version;
        if (!challenge || challenge.status !== 'active' ||
            new Date(challenge.expires_at).getTime() <= Date.now() ||
            !challengeTargetMatches ||
            ![challenge.creator_player_id, challenge.opponent_player_id].includes(playerId)) {
          return res.status(409).json({ error: 'friend_challenge_not_available' });
        }
        if (player.player_kind === 'child') {
          const { data: parentalSettings, error: parentalError } = await supabase
            .from('parental_settings')
            .select('social_features_disabled')
            .eq('player_id', playerId)
            .maybeSingle();
          if (parentalError) throw parentalError;
          if (parentalSettings?.social_features_disabled !== false) {
            return res.status(403).json({ error: 'social_features_disabled_by_parent' });
          }
        }
      }

      if (dailyChallengeId) {
        const { data: challenge, error: challengeError } = await supabase
          .from('daily_challenges')
          .select('id,level_id,challenge_date,status')
          .eq('id', dailyChallengeId)
          .eq('level_id', levelId)
          .eq('challenge_date', new Date().toISOString().slice(0, 10))
          .eq('status', 'published')
          .maybeSingle();
        if (challengeError) throw challengeError;
        if (!challenge) return res.status(409).json({ error: 'daily_challenge_not_available' });
      }

      if (tournamentRoundId) {
        const { data: round, error: roundError } = await supabase
          .from('tournament_rounds')
          .select('id,tournament_id,level_id,status,opens_at,closes_at,tournaments!inner(status,starts_at,ends_at)')
          .eq('id', tournamentRoundId)
          .eq('level_id', levelId)
          .maybeSingle();
        if (roundError) throw roundError;
        if (!round || !isTournamentRoundPlayable(round, round.tournaments)) {
          return res.status(409).json({ error: 'tournament_round_not_open' });
        }
        const { data: participant, error: participantError } = await supabase
          .from('tournament_participants')
          .select('status')
          .eq('tournament_id', round.tournament_id)
          .eq('player_id', playerId)
          .maybeSingle();
        if (participantError) throw participantError;
        if (participant?.status !== 'active') return res.status(403).json({ error: 'tournament_registration_required' });
        if (player.player_kind === 'child') {
          const { data: parentalSettings, error: parentalError } = await supabase
            .from('parental_settings')
            .select('social_features_disabled')
            .eq('player_id', playerId)
            .maybeSingle();
          if (parentalError) throw parentalError;
          if (parentalSettings?.social_features_disabled !== false) {
            return res.status(403).json({ error: 'social_features_disabled_by_parent' });
          }
        }
      }

      const { data: session, error: sessionError } = await supabase
        .from('attempt_sessions')
        .insert({
          parent_user_id: req.user.id,
          player_id: playerId,
          level_id: levelId,
          content_version: level.content_version,
          ...(friendChallengeId ? { friend_challenge_id: friendChallengeId } : {}),
          ...(dailyChallengeId ? { daily_challenge_id: dailyChallengeId } : {}),
          ...(tournamentRoundId ? { tournament_round_id: tournamentRoundId } : {}),
        })
        .select('id,expires_at')
        .single();
      if (sessionError) throw sessionError;
      res.status(201).json({ attemptId: session.id, expiresAt: session.expires_at, contentVersion: level.content_version });
    } catch (error) {
      next(error);
    }
  });

  // Failed answers are owned by the signed-in player and recorded through an
  // idempotent service-role RPC. The client never writes cooldown rows directly.
  app.post('/api/v1/attempts/failure', actionLimiter, requireUser, async (req, res, next) => {
    try {
      const parsed = failedAttemptSchema.safeParse(req.body);
      if (!parsed.success) {
        return res.status(400).json({ error: 'invalid_request', details: parsed.error.flatten() });
      }
      const { requestId, playerId, levelId, occurredAt } = parsed.data;
      if (!(await ownedPlayer(req.user.id, playerId))) {
        return res.status(403).json({ error: 'player_not_owned' });
      }
      const { data: level, error: levelError } = await supabase
        .from('game_levels')
        .select('id')
        .eq('id', levelId)
        .maybeSingle();
      if (levelError) throw levelError;
      if (!level) return res.status(404).json({ error: 'level_not_found' });

      const { data, error } = await supabase.rpc('record_level_attempt_failure_idempotent', {
        p_request_id: requestId,
        p_player_id: playerId,
        p_level_id: levelId,
        p_occurred_at: occurredAt ?? new Date().toISOString(),
      });
      if (error) throw error;
      const result = data && typeof data === 'object' ? data : {};
      res.json({ ok: true, ...result });
    } catch (error) {
      next(error);
    }
  });

  app.post('/api/v1/attempts/submit', actionLimiter, requireUser, async (req, res, next) => {
    try {
      const parsed = submitSchema.safeParse(req.body);
      if (!parsed.success) return res.status(400).json({ error: 'invalid_request', details: parsed.error.flatten() });
      const { attemptId, ...answers } = parsed.data;
      const { data: session, error: sessionError } = await supabase
        .from('attempt_sessions')
        .select('id,parent_user_id,player_id,level_id,content_version,started_at,expires_at,completed_at')
        .eq('id', attemptId)
        .eq('parent_user_id', req.user.id)
        .maybeSingle();
      if (sessionError) throw sessionError;
      if (!session) return res.status(404).json({ error: 'attempt_session_not_found' });
      if (session.completed_at) return res.status(409).json({ error: 'attempt_already_submitted' });
      const startedAt = new Date(session.started_at).getTime();
      const expiresAt = new Date(session.expires_at).getTime();
      const now = Date.now();
      if (!Number.isFinite(startedAt) || now > expiresAt || now - startedAt < 1000) {
        return res.status(422).json({ error: 'attempt_session_expired_or_too_fast' });
      }
      if (!(await ownedPlayer(req.user.id, session.player_id))) return res.status(403).json({ error: 'player_not_owned' });
      const { data: activeCooldown, error: activeCooldownError } = await supabase.rpc(
        'get_level_attempt_cooldown',
        { p_player_id: session.player_id, p_level_id: session.level_id },
      );
      if (activeCooldownError) throw activeCooldownError;
      const activeCooldownSeconds = Math.max(0, Number(activeCooldown?.cooldown_seconds ?? 0));
      if (activeCooldownSeconds > 0) {
        return res.status(429).json({
          error: 'level_cooldown_active',
          cooldown_seconds: activeCooldownSeconds,
          cooldown_until: activeCooldown?.cooldown_until ?? null,
        });
      }

      const { data: level, error: levelError } = await supabase
        .from('game_levels')
        .select('id,content_version,status,game_modes!inner(status,game_worlds!inner(status))')
        .eq('id', session.level_id)
        .eq('status', 'published')
        .eq('game_modes.status', 'published')
        .eq('game_modes.game_worlds.status', 'published')
        .single();
      if (levelError) throw levelError;
      if (level.content_version !== session.content_version) {
        return res.status(409).json({ error: 'content_version_changed_restart_attempt' });
      }
      const { data: contentRow, error: contentError } = await supabase
        .from('level_content')
        .select('content')
        .eq('level_id', session.level_id)
        .single();
      if (contentError) throw contentError;

      const duration = Math.floor((now - startedAt) / 1000);
      const evaluation = evaluateLevel(contentRow.content, answers, duration);
      if (!evaluation.accepted) return res.status(422).json({ error: evaluation.reason });

      const { data: result, error: rpcError } = await supabase.rpc('record_level_attempt', {
        p_parent_user_id: req.user.id,
        p_player_id: session.player_id,
        p_level_id: session.level_id,
        p_client_attempt_id: attemptId,
        p_score: evaluation.score,
        p_stars: evaluation.stars,
        p_completed: true,
        p_duration_seconds: evaluation.durationSeconds,
        p_content_version: session.content_version,
        p_coin_reward: evaluation.coinReward,
        p_xp_reward: evaluation.xpReward,
      });
      if (rpcError) throw rpcError;

      const { error: updateError } = await supabase
        .from('attempt_sessions')
        .update({ completed_at: new Date().toISOString() })
        .eq('id', attemptId)
        .is('completed_at', null);
      if (updateError) throw updateError;
      const { error: cooldownResetError } = await supabase.rpc('reset_level_attempt_failures', {
        p_player_id: session.player_id,
        p_level_id: session.level_id,
      });
      if (cooldownResetError) {
        // The score and wallet transaction has already committed. Keep the
        // successful result visible while recording the reset failure safely.
        console.error('Could not reset completed-level cooldown:', cooldownResetError.message);
      }
      res.json({ ok: true, evaluation, result });
    } catch (error) {
      next(error);
    }
  });

  app.post('/api/v1/sync/claim-guest', actionLimiter, requireUser, async (req, res, next) => {
    try {
      const parsed = claimSchema.safeParse(req.body);
      if (!parsed.success) return res.status(400).json({ error: 'invalid_request', details: parsed.error.flatten() });
      const { playerId, claimId, progress } = parsed.data;
      if (!(await ownedPlayer(req.user.id, playerId))) return res.status(403).json({ error: 'player_not_owned' });
      const { data, error } = await supabase.rpc('claim_guest_progress', {
        p_parent_user_id: req.user.id,
        p_player_id: playerId,
        p_claim_id: claimId,
        p_progress: progress,
      });
      if (error) throw error;
      res.json({ ok: true, ...data, importedLevels: data.imported_levels });
    } catch (error) {
      next(error);
    }
  });

  app.post('/api/v1/admin/leaderboard/seasons', actionLimiter, requireUser, async (req, res, next) => {
    try {
      const parsed = adminLeaderboardSeasonSchema.safeParse(req.body);
      if (!parsed.success) return res.status(400).json({ error: 'invalid_request', details: parsed.error.flatten() });
      const actor = await requireAdminActor(req.user.id);
      if (!actor) return res.status(403).json({ error: 'admin_permission_required' });
      const { data, error } = await supabase.rpc('admin_upsert_leaderboard_season', {
        p_actor_user_id: req.user.id,
        p_season_key: parsed.data.seasonKey,
        p_title_ar: parsed.data.titleAr,
        p_starts_at: parsed.data.startsAt,
        p_ends_at: parsed.data.endsAt,
        p_status: parsed.data.status,
        p_request_id: parsed.data.requestId,
      });
      if (error) {
        if (error.code === '42501') return res.status(403).json({ error: 'admin_permission_required' });
        if (error.code === '22023') return res.status(400).json({ error: 'invalid_leaderboard_season' });
        throw error;
      }
      return res.json({ ok: true, season: data });
    } catch (error) { next(error); }
  });

  app.post('/api/v1/admin/wallet/adjust', actionLimiter, requireUser, async (req, res, next) => {
    try {
      const parsed = adminWalletAdjustSchema.safeParse(req.body);
      if (!parsed.success) return res.status(400).json({ error: 'invalid_request', details: parsed.error.flatten() });
      const actor = await requireAdminActor(req.user.id);
      if (!actor) return res.status(403).json({ error: 'admin_permission_required' });
      const { data, error } = await supabase.rpc('admin_adjust_player_wallet', {
        p_actor_user_id: req.user.id,
        p_player_id: parsed.data.playerId,
        p_currency: parsed.data.currency,
        p_amount: parsed.data.amount,
        p_reason: parsed.data.reason,
        p_request_id: parsed.data.requestId,
      });
      if (error) throw error;
      return res.json({ ok: true, ...data });
    } catch (error) {
      next(error);
    }
  });

  app.get('/api/v1/admin/notifications/:jobId/summary', requireUser, async (req, res, next) => {
    try {
      const jobId = z.string().uuid().safeParse(req.params.jobId);
      if (!jobId.success) return res.status(400).json({ error: 'invalid_notification_job_id' });
      const actor = await requireAdminActor(req.user.id, ['owner', 'admin', 'analyst', 'support']);
      if (!actor) return res.status(403).json({ error: 'admin_permission_required' });
      const { data: job, error: jobError } = await supabase.from('admin_notification_jobs')
        .select('id,title_ar,status,recipient_count,scheduled_at,sent_at,error_code')
        .eq('id', jobId.data).maybeSingle();
      if (jobError) throw jobError;
      if (!job) return res.status(404).json({ error: 'notification_job_not_found' });
      const { data: deliveries, error: deliveryError } = await supabase.from('player_push_deliveries')
        .select('status,player_notifications!inner(job_id)')
        .eq('player_notifications.job_id', job.id)
        .limit(10000);
      if (deliveryError) throw deliveryError;
      const counts = { pending: 0, sending: 0, sent: 0, failed: 0, skipped: 0 };
      for (const row of deliveries ?? []) if (Object.hasOwn(counts, row.status)) counts[row.status]++;
      return res.json({ ok: true, job, inboxRecipients: Number(job.recipient_count ?? 0), push: counts, pushDeviceDeliveries: (deliveries ?? []).length });
    } catch (error) { next(error); }
  });

  app.post('/api/v1/admin/notifications', actionLimiter, requireUser, async (req, res, next) => {
    try {
      const parsed = adminNotificationSchema.safeParse(req.body);
      if (!parsed.success) return res.status(400).json({ error: 'invalid_request', details: parsed.error.flatten() });
      const actor = await requireAdminActor(req.user.id);
      if (!actor) return res.status(403).json({ error: 'admin_permission_required' });
      const selectedIds = [...new Set(parsed.data.selectedPlayerIds)];
      const scheduledAt = parsed.data.scheduledAt ?? new Date().toISOString();
      const scheduleMs = new Date(scheduledAt).getTime();
      // The SQL RPC performs schedule-window validation only for new jobs.
      // Do not reject an idempotent retry merely because its original schedule
      // time has passed while the client was waiting for a response.
      if (!Number.isFinite(scheduleMs)) {
        return res.status(400).json({ error: 'notification_schedule_invalid' });
      }
      const { data, error } = await supabase.rpc('admin_schedule_notification_job', {
        p_actor_user_id: req.user.id,
        p_title_ar: parsed.data.title,
        p_body_ar: parsed.data.body,
        p_audience: parsed.data.audience,
        p_selected_player_ids: parsed.data.audience === 'selected' ? selectedIds : [],
        p_scheduled_at: scheduledAt,
        p_request_id: parsed.data.requestId,
        p_image_url: parsed.data.imageUrl ?? null,
      });
      if (error) {
        if (error.code === '42501') return res.status(403).json({ error: 'admin_permission_required' });
        if (error.code === '22023') return res.status(400).json({ error: 'invalid_notification_request' });
        throw error;
      }
      return res.status(data?.already_exists ? 200 : 201).json({ ok: true, ...data });
    } catch (error) {
      next(error);
    }
  });

  app.get('/api/v1/progress/:playerId', requireUser, async (req, res, next) => {
    try {
      const playerId = z.string().uuid().safeParse(req.params.playerId);
      if (!playerId.success) return res.status(400).json({ error: 'invalid_player_id' });
      if (!(await ownedPlayer(req.user.id, playerId.data))) return res.status(403).json({ error: 'player_not_owned' });
      const [{ data: progress, error: progressError }, { data: wallet, error: walletError }] = await Promise.all([
        supabase.from('player_progress').select('level_id,best_score,best_stars,completed,attempts_count,last_played_at,content_version,server_verified').eq('player_id', playerId.data),
        supabase.from('player_wallets').select('coins_balance,gems_balance,xp_balance').eq('player_id', playerId.data).maybeSingle(),
      ]);
      if (progressError) throw progressError;
      if (walletError) throw walletError;
      res.json({ progress: progress ?? [], wallet: wallet ?? { coins_balance: 0, gems_balance: 0, xp_balance: 0 } });
    } catch (error) {
      next(error);
    }
  });

  app.use('/api/v1', createEngagementRouter({ supabase, requireUser, ownedPlayer }));

  app.use((error, _req, res, _next) => {
    // Log only a safe diagnostic; never return SQL/provider internals to clients.
    console.error('API request failed:', error?.message ?? 'unknown_error');
    if (res.headersSent) return;
    res.status(500).json({ error: 'internal_server_error' });
  });
  return app;
}
