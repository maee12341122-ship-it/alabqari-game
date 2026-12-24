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
});
