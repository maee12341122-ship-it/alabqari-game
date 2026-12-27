import 'dotenv/config';
import { createApp } from './app.js';
import { createServiceClient } from './supabase.js';
import { createFirebaseMessaging, dispatchPendingPushNotifications } from './push.js';

const port = Number.parseInt(process.env.PORT ?? '8080', 10);
const allowedOrigins = (process.env.CORS_ORIGINS ?? '')
  .split(',')
  .map((origin) => origin.trim())
  .filter(Boolean);
const supabase = createServiceClient();
let pushMessaging = null;
try {
  pushMessaging = await createFirebaseMessaging(process.env);
  if (!pushMessaging) console.log('FCM push delivery is disabled; in-app notifications remain active.');
} catch (error) {
  console.error('FCM configuration is invalid; push delivery is disabled:', error?.message ?? 'configuration_error');
}
const app = createApp({ supabase, allowedOrigins });

app.listen(port, '0.0.0.0', () => {
  console.log(`AL ABQARI API listening on port ${port}`);
  // Dispatch due in-app notification jobs. The RPC is service-role-only and
  // uses SKIP LOCKED + unique inbox keys, so multiple API instances are safe.
  const dispatchNotifications = async () => {
    try {
      const { data, error } = await supabase.rpc('dispatch_due_admin_notification_jobs', { p_limit: 20 });
      if (error) {
        if (error.code !== 'PGRST202' && error.code !== '42883') {
          console.error('Notification scheduler failed:', error.message);
        }
        return;
      }
      if (Number(data) > 0) console.log(`Dispatched ${data} notification job(s)`);
    } catch (error) {
      console.error('Notification scheduler failed:', error?.message ?? 'unknown_error');
    }
  };
  void dispatchNotifications();
  const dispatchReleases = async () => {
    try {
      const { data, error } = await supabase.rpc('admin_process_due_releases', { p_limit: 25 });
      if (error) {
        if (error.code !== 'PGRST202' && error.code !== '42883') {
          console.error('Content release scheduler failed:', error.message);
        }
        return;
      }
      if (Number(data) > 0) console.log(`Applied ${data} scheduled content release(s)`);
    } catch (error) {
      console.error('Content release scheduler failed:', error?.message ?? 'unknown_error');
    }
  };
  void dispatchReleases();
  const dispatchPush = async () => {
    if (!pushMessaging) return;
    try {
      const result = await dispatchPendingPushNotifications({
        supabase,
        messaging: pushMessaging,
        limit: 20,
      });
      if (result.sent > 0 || result.failed > 0) {
        console.log(`FCM deliveries processed: sent=${result.sent}, failed=${result.failed}`);
      }
    } catch (error) {
      console.error('FCM delivery scheduler failed:', error?.message ?? 'unknown_error');
    }
  };
  const scheduler = setInterval(() => {
    void dispatchNotifications().finally(() => {
      void dispatchPush();
      void dispatchReleases();
    });
  }, 30_000);
  scheduler.unref?.();
  void dispatchPush();
});
