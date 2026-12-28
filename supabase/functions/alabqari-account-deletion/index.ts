// AL ABQARI self-service account deletion.
// Requires a verified, recently authenticated user's Supabase session.
// The database trigger from migration 0032 anonymizes purchase links and
// prevents deletion of the last active platform owner via
// public.prepare_account_deletion_before_auth_user_delete().

import { createClient } from '@supabase/supabase-js';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, apikey, content-type, x-client-info',
  'Access-Control-Allow-Methods': 'DELETE, OPTIONS',
};

const json = (status: number, body: Record<string, unknown>) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'content-type': 'application/json; charset=utf-8' },
  });

function requiredEnv(name: string): string {
  const value = Deno.env.get(name)?.trim();
  if (!value) throw new Error(`Missing required secret: ${name}`);
  return value;
}

function jwtPayload(token: string): Record<string, unknown> {
  const part = token.split('.')[1];
  if (!part) throw new Error('invalid_access_token');
  const normalized = part.replace(/-/g, '+').replace(/_/g, '/');
  const decoded = atob(normalized.padEnd(Math.ceil(normalized.length / 4) * 4, '='));
  return JSON.parse(decoded) as Record<string, unknown>;
}

function recentAuthenticationTime(payload: Record<string, unknown>): number {
  const candidates: number[] = [];
  const authTime = Number(payload.auth_time);
  if (Number.isFinite(authTime) && authTime > 0) candidates.push(authTime);

  // Supabase access tokens commonly expose the authentication methods and
  // their timestamps in `amr`. Use the newest verified JWT timestamp when
  // `auth_time` is not present in the token shape for this Auth version.
  const methods = Array.isArray(payload.amr) ? payload.amr : [];
  for (const method of methods) {
    if (!method || typeof method !== 'object') continue;
    const timestamp = Number((method as Record<string, unknown>).timestamp);
    if (Number.isFinite(timestamp) && timestamp > 0) candidates.push(timestamp);
  }
  if (!candidates.length) throw new Error('recent_authentication_required');
  return Math.max(...candidates);
}

Deno.serve(async (request) => {
  if (request.method === 'OPTIONS') {
    return new Response('ok', { status: 200, headers: corsHeaders });
  }
  if (request.method !== 'DELETE') return json(405, { error: 'method_not_allowed' });

  const authorization = request.headers.get('authorization') ?? '';
  const match = /^Bearer\s+(.+)$/i.exec(authorization);
  const accessToken = match?.[1]?.trim();
  if (!accessToken) return json(401, { error: 'authentication_required' });

  try {
    const supabase = createClient(
      requiredEnv('SUPABASE_URL'),
      requiredEnv('SUPABASE_SERVICE_ROLE_KEY'),
      { auth: { persistSession: false, autoRefreshToken: false } },
    );

    // getUser validates the token with Supabase Auth before its claims are used.
    const { data: userData, error: userError } = await supabase.auth.getUser(accessToken);
    if (userError || !userData.user) return json(401, { error: 'invalid_access_token' });
    const user = userData.user;
    if (!user.email_confirmed_at) return json(403, { error: 'email_verification_required' });

    let authTime: number;
    try {
      authTime = recentAuthenticationTime(jwtPayload(accessToken));
    } catch {
      return json(401, { error: 'recent_authentication_required' });
    }
    const now = Math.floor(Date.now() / 1000);
    if (!Number.isFinite(authTime) || authTime > now + 60 || now - authTime > 10 * 60) {
      return json(401, { error: 'recent_authentication_required' });
    }

    const { data: membership, error: membershipError } = await supabase
      .from('admin_members')
      .select('role,is_active')
      .eq('user_id', user.id)
      .maybeSingle();
    if (membershipError) throw membershipError;

    if (membership?.role === 'owner' && membership.is_active === true) {
      const { count, error: ownerCountError } = await supabase
        .from('admin_members')
        .select('user_id', { count: 'exact', head: true })
        .eq('role', 'owner')
        .eq('is_active', true);
      if (ownerCountError) throw ownerCountError;
      if (count == null) throw new Error('active_owner_count_unavailable');
      if (count <= 1) return json(409, { error: 'transfer_owner_role_before_deleting_account' });
    }

    const { error: auditError } = await supabase.from('admin_audit_logs').insert({
      actor_user_id: user.id,
      action: 'account.self_delete_requested',
      entity_type: 'auth_user',
      entity_id: user.id,
      details: { source: 'self_service_edge_function' },
    });
    if (auditError) throw auditError;

    const { error: deleteError } = await supabase.auth.admin.deleteUser(user.id);
    if (deleteError) {
      const message = String(deleteError.message ?? '');
      if (message.includes('transfer_owner_role_before_deleting_account')) {
        return json(409, { error: 'transfer_owner_role_before_deleting_account' });
      }
      throw deleteError;
    }

    return new Response(null, { status: 204, headers: corsHeaders });
  } catch (error) {
    console.error('Account deletion failed:', error);
    return json(500, { error: 'account_deletion_failed' });
  }
});
