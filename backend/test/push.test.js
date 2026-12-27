import test from 'node:test';
import assert from 'node:assert/strict';
import { createFirebaseMessaging, dispatchPendingPushNotifications } from '../src/push.js';

function createSupabaseStub(deliveries) {
  const calls = [];
  const supabase = {
    calls,
    rpc: async (name, args) => {
      calls.push({ type: 'rpc', name, args });
      if (name === 'claim_due_player_push_deliveries') return { data: deliveries, error: null };
      if (name === 'finish_player_push_delivery') {
        return { data: args.p_sent_count === 1 ? 'sent' : args.p_error_code === 'invalid_device_token' ? 'skipped' : 'pending', error: null };
      }
      return { data: null, error: { message: 'unexpected_rpc' } };
    },
    from: (table) => ({
      update: (values) => ({
        eq: async (column, item) => {
          calls.push({ type: 'update', table, values, column, item });
          return { error: null };
        },
      }),
    }),
  };
  return supabase;
}

const delivery = (overrides = {}) => ({
  delivery_id: 'delivery-1',
  notification_id: 'notification-1',
  player_id: 'player-1',
  device_registration_id: 'device-row-1',
  device_identifier: 'valid-device-token-value-00000000000',
  identifier_kind: 'token',
  platform: 'android',
  title_ar: 'رسالة اختبار',
  body_ar: 'محتوى اختبار',
  ...overrides,
});

test('FCM sender remains disabled when no server credentials are configured', async () => {
  assert.equal(await createFirebaseMessaging({}), null);
  const supabase = createSupabaseStub([]);
  const result = await dispatchPendingPushNotifications({ supabase, messaging: null });
  assert.deepEqual(result, { enabled: false, claimed: 0, sent: 0, failed: 0, skipped: 0 });
  assert.equal(supabase.calls.length, 0);
});

test('sends each durable notification/device delivery and records its message id', async () => {
  const supabase = createSupabaseStub([delivery()]);
  let sentMessage;
  const messaging = {
    send: async (message) => {
      sentMessage = message;
      return 'projects/test/messages/1';
    },
  };

  const result = await dispatchPendingPushNotifications({ supabase, messaging });
  assert.deepEqual(result, { enabled: true, claimed: 1, sent: 1, failed: 0, skipped: 0 });
  assert.equal(sentMessage.notification.title, 'رسالة اختبار');
  assert.equal(sentMessage.data.notificationId, 'notification-1');
  const finish = supabase.calls.find((call) => call.name === 'finish_player_push_delivery');
  assert.equal(finish.args.p_sent_count, 1);
  assert.equal(finish.args.p_message_id, 'projects/test/messages/1');
});

test('new Firebase Installation IDs are sent using the Admin SDK fid field', async () => {
  const fid = 'cAbCDEFGhijkLMNopQRstu';
  const supabase = createSupabaseStub([delivery({
    device_identifier: fid,
    identifier_kind: 'fid',
  })]);
  let sentMessage;
  const messaging = {
    send: async (message) => {
      sentMessage = message;
      return 'projects/test/messages/fid-1';
    },
  };

  const result = await dispatchPendingPushNotifications({ supabase, messaging });
  assert.deepEqual(result, { enabled: true, claimed: 1, sent: 1, failed: 0, skipped: 0 });
  assert.equal(sentMessage.fid, fid);
  assert.equal('token' in sentMessage, false);
});

test('invalid device tokens are disabled and their delivery is skipped', async () => {
  const supabase = createSupabaseStub([delivery()]);
  const messaging = {
    send: async () => {
      const error = new Error('unregistered');
      error.code = 'messaging/registration-token-not-registered';
      throw error;
    },
  };
  const result = await dispatchPendingPushNotifications({ supabase, messaging });
  assert.deepEqual(result, { enabled: true, claimed: 1, sent: 0, failed: 0, skipped: 1 });
  const deactivate = supabase.calls.find((call) => call.type === 'update');
  assert.equal(deactivate.table, 'player_push_devices');
  assert.equal(deactivate.column, 'id');
  assert.equal(deactivate.item, 'device-row-1');
  const finish = supabase.calls.find((call) => call.name === 'finish_player_push_delivery');
  assert.equal(finish.args.p_error_code, 'invalid_device_token');
});

test('an empty device token is skipped without sending', async () => {
  const supabase = createSupabaseStub([delivery({ device_identifier: null })]);
  const messaging = { send: async () => { throw new Error('should_not_send'); } };
  const result = await dispatchPendingPushNotifications({ supabase, messaging });
  assert.equal(result.skipped, 1);
  const finish = supabase.calls.find((call) => call.name === 'finish_player_push_delivery');
  assert.equal(finish.args.p_error_code, 'no_active_device');
});

test('temporary FCM failures are scheduled for retry', async () => {
  const supabase = createSupabaseStub([delivery()]);
  const messaging = {
    send: async () => {
      const error = new Error('temporary outage');
      error.code = 'messaging/server-unavailable';
      throw error;
    },
  };
  const result = await dispatchPendingPushNotifications({ supabase, messaging });
  assert.deepEqual(result, { enabled: true, claimed: 1, sent: 0, failed: 0, skipped: 0 });
  const finish = supabase.calls.find((call) => call.name === 'finish_player_push_delivery');
  assert.equal(finish.args.p_failed_count, 1);
  assert.equal(finish.args.p_error_code, 'messaging/server-unavailable');
});
