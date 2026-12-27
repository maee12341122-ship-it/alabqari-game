const INVALID_TOKEN_CODES = new Set([
  'messaging/registration-token-not-registered',
  'messaging/invalid-registration-token',
]);

function safeErrorCode(error) {
  const code = String(error?.code ?? 'push_send_failed');
  return /^[a-z0-9_./-]{1,100}$/i.test(code) ? code : 'push_send_failed';
}

/**
 * Create the Firebase Admin sender from a server-only service account JSON
 * environment variable or Application Default Credentials. It returns null
 * when not configured so in-app notifications continue to work without FCM.
 */
export async function createFirebaseMessaging(env = process.env) {
  const rawAccount = String(env.FIREBASE_SERVICE_ACCOUNT_JSON ?? '').trim();
  const projectId = String(env.FIREBASE_PROJECT_ID ?? env.GOOGLE_CLOUD_PROJECT ?? '').trim();
  if (!rawAccount && !env.GOOGLE_APPLICATION_CREDENTIALS) return null;

  const [{ getApps, initializeApp, cert, applicationDefault }, { getMessaging }] =
    await Promise.all([
      import('firebase-admin/app'),
      import('firebase-admin/messaging'),
    ]);

  let credential;
  let resolvedProjectId = projectId;
  if (rawAccount) {
    let serviceAccount;
    try {
      serviceAccount = JSON.parse(rawAccount);
    } catch {
      throw new Error('FIREBASE_SERVICE_ACCOUNT_JSON must contain valid JSON.');
    }
    if (!serviceAccount.project_id || !serviceAccount.client_email || !serviceAccount.private_key) {
      throw new Error('Firebase service account JSON is missing required fields.');
    }
    serviceAccount.private_key = String(serviceAccount.private_key).replace(/\\n/g, '\n');
    resolvedProjectId ||= serviceAccount.project_id;
    credential = cert(serviceAccount);
  } else {
    credential = applicationDefault();
  }

  if (!resolvedProjectId) {
    throw new Error('FIREBASE_PROJECT_ID or GOOGLE_CLOUD_PROJECT is required for FCM.');
  }
  const appName = `alabqari-push-${resolvedProjectId}`;
  const existing = getApps().find((app) => app.name === appName);
  const firebaseApp = existing ?? initializeApp({ credential, projectId: resolvedProjectId }, appName);
  return getMessaging(firebaseApp);
}

async function finishDelivery(supabase, deliveryId, sentCount, failedCount, errorCode, messageId) {
  const { data, error } = await supabase.rpc('finish_player_push_delivery', {
    p_delivery_id: deliveryId,
    p_sent_count: sentCount,
    p_failed_count: failedCount,
    p_error_code: errorCode,
    p_message_id: messageId,
  });
  if (error) throw error;
  return data;
}

/** Dispatch a bounded batch; each database row is exactly one notification/device pair. */
export async function dispatchPendingPushNotifications({ supabase, messaging, limit = 20 }) {
  if (!messaging) return { enabled: false, claimed: 0, sent: 0, failed: 0, skipped: 0 };
  const { data, error } = await supabase.rpc('claim_due_player_push_deliveries', {
    p_limit: Math.max(1, Math.min(100, Number(limit) || 20)),
  });
  if (error) throw error;

  const deliveries = Array.isArray(data) ? data : [];
  let sent = 0;
  let failed = 0;
  let skipped = 0;
  for (const delivery of deliveries) {
    const identifier = typeof delivery.device_identifier === 'string'
      ? delivery.device_identifier
      : '';
    const identifierKind = delivery.identifier_kind === 'fid' ? 'fid' : 'token';
    const minimumLength = identifierKind === 'fid' ? 10 : 20;
    if (identifier.length < minimumLength) {
      await finishDelivery(supabase, delivery.delivery_id, 0, 0, 'no_active_device', null);
      skipped += 1;
      continue;
    }

    try {
      const imageUrl = typeof delivery.image_url === 'string' && delivery.image_url.startsWith('https://')
        ? delivery.image_url : null;
      const destination = identifierKind === 'fid'
        ? { fid: identifier }
        : { token: identifier };
      const messageId = await messaging.send({
        ...destination,
        notification: {
          title: String(delivery.title_ar ?? 'العبقري').slice(0, 100),
          body: String(delivery.body_ar ?? '').slice(0, 1000),
          ...(imageUrl ? { imageUrl } : {}),
        },
        data: {
          notificationId: String(delivery.notification_id),
          playerId: String(delivery.player_id),
        },
        android: {
          priority: 'high',
          notification: { tag: String(delivery.notification_id) },
        },
        webpush: { notification: { tag: String(delivery.notification_id), renotify: false, requireInteraction: false, ...(imageUrl ? { image: imageUrl } : {}) } },
      });
      const status = await finishDelivery(
        supabase,
        delivery.delivery_id,
        1,
        0,
        null,
        String(messageId ?? '').slice(0, 200),
      );
      if (status === 'sent') sent += 1;
      else if (status === 'failed') failed += 1;
      else if (status === 'skipped') skipped += 1;
    } catch (sendError) {
      const errorCode = safeErrorCode(sendError);
      if (INVALID_TOKEN_CODES.has(errorCode)) {
        const { error: deactivateError } = await supabase
          .from('player_push_devices')
          .update({ is_active: false, updated_at: new Date().toISOString() })
          .eq('id', delivery.device_registration_id);
        if (deactivateError) {
          await finishDelivery(supabase, delivery.delivery_id, 0, 1, 'invalid_token_cleanup_failed', null);
          failed += 1;
          continue;
        }
        await finishDelivery(supabase, delivery.delivery_id, 0, 1, 'invalid_device_token', null);
        skipped += 1;
        continue;
      }
      const status = await finishDelivery(
        supabase,
        delivery.delivery_id,
        0,
        1,
        errorCode,
        null,
      );
      if (status === 'failed') failed += 1;
    }
  }
  return { enabled: true, claimed: deliveries.length, sent, failed, skipped };
}
