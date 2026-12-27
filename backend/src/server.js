import 'dotenv/config';
import { createApp } from './app.js';
import { createServiceClient } from './supabase.js';

const port = Number.parseInt(process.env.PORT ?? '8080', 10);
const allowedOrigins = (process.env.CORS_ORIGINS ?? '')
  .split(',')
  .map((origin) => origin.trim())
  .filter(Boolean);
const supabase = createServiceClient();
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
  const scheduler = setInterval(() => void dispatchNotifications(), 30_000);
  scheduler.unref?.();
});
