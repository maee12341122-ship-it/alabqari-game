// AL ABQARI push dispatcher.
// This is the only application Edge Function in the no-Node architecture.
// Invoke it from Supabase Cron. The caller
// cannot choose a player or device target; targets are claimed server-side.

import { createClient } from '@supabase/supabase-js';

type Delivery = {
  delivery_id: string;
  notification_id: string;
  player_id: string;
  device_registration_id: string;
  device_identifier: string;
  platform: 'android' | 'web';
  title_ar: string;
  body_ar: string;
  image_url?: string | null;
};

type FcmError = {
  error?: {
    status?: string;
    message?: string;
    details?: Array<{ errorCode?: string; '@type'?: string }>;
  };
};

const json = (status: number, body: Record<string, unknown>) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { 'content-type': 'application/json; charset=utf-8' },
  });

function requiredEnv(name: string): string {
  const value = Deno.env.get(name)?.trim();
  if (!value) throw new Error(`Missing required secret: ${name}`);
  return value;
}

function loadServiceAccount() {
  let account: Record<string, unknown>;
  try {
    account = JSON.parse(requiredEnv('FIREBASE_SERVICE_ACCOUNT_JSON'));
  } catch {
    throw new Error('FIREBASE_SERVICE_ACCOUNT_JSON must be valid JSON.');
  }
  const clientEmail = String(account.client_email ?? '').trim();
  const privateKey = String(account.private_key ?? '').replace(/\\n/g, '\n');
  const projectId = requiredEnv('FIREBASE_PROJECT_ID');
  if (!clientEmail || !privateKey) {
    throw new Error('Firebase service-account JSON is missing client_email or private_key.');
  }
  if (account.project_id && String(account.project_id) !== projectId) {
    throw new Error('FIREBASE_PROJECT_ID does not match the service account project_id.');
  }
  return { clientEmail, privateKey, projectId };
}

let cachedAccessToken: { value: string; expiresAt: number } | null = null;
const encoder = new TextEncoder();

function base64Url(bytes: Uint8Array): string {
  let binary = '';
  for (let offset = 0; offset < bytes.length; offset += 0x8000) {
    binary += String.fromCharCode(...bytes.subarray(offset, offset + 0x8000));
  }
  return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/g, '');
}

function base64UrlJson(value: Record<string, unknown>): string {
  return base64Url(encoder.encode(JSON.stringify(value)));
}

function privateKeyBytes(pem: string): Uint8Array {
  const body = pem
    .replace(/-----BEGIN PRIVATE KEY-----/g, '')
    .replace(/-----END PRIVATE KEY-----/g, '')
    .replace(/\s+/g, '');
  if (!body) throw new Error('Firebase service-account private key is empty.');
  const binary = atob(body);
  return Uint8Array.from(binary, (character) => character.charCodeAt(0));
}

async function getFcmAccessToken(): Promise<string> {
  if (cachedAccessToken && cachedAccessToken.expiresAt > Date.now() + 60_000) {
    return cachedAccessToken.value;
  }

  const account = loadServiceAccount();
  const issuedAt = Math.floor(Date.now() / 1000);
  const header = base64UrlJson({ alg: 'RS256', typ: 'JWT' });
  const claims = base64UrlJson({
    iss: account.clientEmail,
    scope: 'https://www.googleapis.com/auth/firebase.messaging',
    aud: 'https://oauth2.googleapis.com/token',
    iat: issuedAt,
    exp: issuedAt + 3600,
  });
  const unsignedAssertion = `${header}.${claims}`;
  const signingKey = await crypto.subtle.importKey(
    'pkcs8',
    privateKeyBytes(account.privateKey),
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const signature = await crypto.subtle.sign(
    'RSASSA-PKCS1-v1_5',
    signingKey,
    encoder.encode(unsignedAssertion),
  );
  const assertion = `${unsignedAssertion}.${base64Url(new Uint8Array(signature))}`;
  const response = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'content-type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion,
    }),
  });
  const credentials = await response.json().catch(() => ({})) as {
    access_token?: string;
    expires_in?: number;
    error?: string;
  };
  if (!response.ok || !credentials.access_token) {
    throw new Error(`Google OAuth token exchange failed: ${credentials.error ?? response.status}`);
  }
  const expiresIn = Math.max(60, Number(credentials.expires_in ?? 3600));
  cachedAccessToken = {
    value: credentials.access_token,
    expiresAt: Date.now() + expiresIn * 1000,
  };
  return credentials.access_token;
}
async function finish(
  supabase: ReturnType<typeof createClient>,
  deliveryId: string,
  sent: number,
  failed: number,
  code: string | null,
  messageId: string | null,
) {
  const { data, error } = await supabase.rpc('finish_player_push_delivery', {
    p_delivery_id: deliveryId,
    p_sent_count: sent,
    p_failed_count: failed,
    p_error_code: code,
    p_message_id: messageId,
  });
  if (error) throw error;
  return data as string;
}

async function sendFcm(delivery: Delivery): Promise<string> {
  const { projectId } = loadServiceAccount();
  const accessToken = await getFcmAccessToken();
  const notification: Record<string, unknown> = {
    title: String(delivery.title_ar || 'العبقري').slice(0, 100),
    body: String(delivery.body_ar || '').slice(0, 1000),
  };
  if (delivery.image_url && /^https:\/\//i.test(delivery.image_url)) {
    notification.image = delivery.image_url;
  }
  const message: Record<string, unknown> = {
    token: delivery.device_identifier,
    notification,
    data: {
      notificationId: String(delivery.notification_id),
      playerId: String(delivery.player_id),
    },
  };
  if (delivery.platform === 'android') {
    message.android = {
      priority: 'HIGH',
      notification: {
        tag: String(delivery.notification_id),
        ...(delivery.image_url && /^https:\/\//i.test(delivery.image_url)
          ? { imageUrl: delivery.image_url } : {}),
      },
    };
  } else {
    message.webpush = {
      notification: {
        tag: String(delivery.notification_id),
        renotify: false,
        requireInteraction: false,
        ...(delivery.image_url && /^https:\/\//i.test(delivery.image_url)
          ? { image: delivery.image_url } : {}),
      },
    };
  }

  const response = await fetch(
    `https://fcm.googleapis.com/v1/projects/${encodeURIComponent(projectId)}/messages:send`,
    {
      method: 'POST',
      headers: {
        authorization: `Bearer ${accessToken}`,
        'content-type': 'application/json',
      },
      body: JSON.stringify({ message }),
    },
  );
  const payload = await response.json().catch(() => ({})) as FcmError & { name?: string };
  if (!response.ok) {
    const errorCodes = (payload.error?.details ?? [])
      .map((detail) => detail.errorCode)
      .filter((code): code is string => typeof code === 'string');
    const code = errorCodes[0] ?? payload.error?.status ?? `HTTP_${response.status}`;
    const error = new Error(payload.error?.message ?? `FCM request failed (${response.status}).`);
    Object.assign(error, { code, httpStatus: response.status });
    throw error;
  }
  if (typeof payload.name !== 'string' || payload.name.length > 200) {
    throw new Error('FCM returned an invalid message response.');
  }
  return payload.name;
}

Deno.serve(async (request) => {
  if (request.method !== 'POST') return json(405, { error: 'method_not_allowed' });

  let expectedSecret: string;
  try {
    expectedSecret = requiredEnv('ALABQARI_PUSH_DISPATCH_SECRET');
  } catch {
    return json(503, { error: 'push_dispatch_not_configured' });
  }
  const suppliedSecret = request.headers.get('x-alabqari-push-secret') ?? '';
  if (!suppliedSecret || suppliedSecret !== expectedSecret) {
    return json(401, { error: 'unauthorized' });
  }

  try {
    const supabase = createClient(
      requiredEnv('SUPABASE_URL'),
      requiredEnv('SUPABASE_SERVICE_ROLE_KEY'),
      { auth: { persistSession: false, autoRefreshToken: false } },
    );
    // Expand due campaigns into the player inbox before claiming their push
    // deliveries. Both queue processors are service-role-only SQL functions.
    const { data: notificationJobsDispatched, error: notificationError } =
      await supabase.rpc('dispatch_due_admin_notification_jobs', { p_limit: 50 });
    if (notificationError) throw notificationError;

    const { data: releasesProcessed, error: releaseError } =
      await supabase.rpc('admin_process_due_releases', { p_limit: 50 });
    if (releaseError) throw releaseError;

    const { data, error } = await supabase.rpc('claim_due_player_push_deliveries', { p_limit: 50 });
    if (error) throw error;

    const deliveries = (Array.isArray(data) ? data : []) as Delivery[];
    let sent = 0;
    let failed = 0;
    let skipped = 0;

    for (const delivery of deliveries) {
      const identifier = String(delivery.device_identifier ?? '');
      if (!identifier) {
        await finish(supabase, delivery.delivery_id, 0, 0, 'no_active_device', null);
        skipped++;
        continue;
      }

      try {
        const messageId = await sendFcm(delivery);
        const state = await finish(supabase, delivery.delivery_id, 1, 0, null, messageId);
        if (state === 'sent') sent++;
        else if (state === 'failed') failed++;
        else if (state === 'skipped') skipped++;
      } catch (sendError) {
        const rawCode = String((sendError as { code?: unknown })?.code ?? 'push_send_failed');
        const httpStatus = Number((sendError as { httpStatus?: unknown })?.httpStatus ?? 0);
        // Only deactivate a target when FCM explicitly says it is unregistered.
        // INVALID_ARGUMENT can also mean a malformed payload and must not
        // silently disable an otherwise valid user's device.
        const invalidRegistration = rawCode === 'UNREGISTERED' ||
          rawCode === 'messaging/registration-token-not-registered';

        if (invalidRegistration) {
          const { error: deactivateError } = await supabase
            .from('player_push_devices')
            .update({ is_active: false, updated_at: new Date().toISOString() })
            .eq('id', delivery.device_registration_id);
          if (deactivateError) {
            await finish(supabase, delivery.delivery_id, 0, 1, 'invalid_device_cleanup_failed', null);
            failed++;
          } else {
            await finish(supabase, delivery.delivery_id, 0, 1, 'unregistered_device', null);
            skipped++;
          }
          continue;
        }

        const safeCode = /^[a-z0-9_./-]{1,100}$/i.test(rawCode) ? rawCode : 'push_send_failed';
        const state = await finish(
          supabase,
          delivery.delivery_id,
          0,
          1,
          httpStatus > 0 ? `${safeCode}_${httpStatus}`.slice(0, 100) : safeCode,
          null,
        );
        if (state === 'failed') failed++;
      }
    }

    return json(200, { ok: true, notificationJobsDispatched, releasesProcessed, claimed: deliveries.length, sent, failed, skipped });
  } catch (error) {
    console.error('AL ABQARI push dispatch failed:', error);
    return json(500, { error: 'push_dispatch_failed' });
  }
});
