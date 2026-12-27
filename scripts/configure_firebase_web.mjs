import { readFile, writeFile, rm } from 'node:fs/promises';
import { resolve } from 'node:path';

const root = resolve(import.meta.dirname, '..');
const template = resolve(root, 'app/tool/firebase-messaging-sw.js.template');
const target = resolve(root, 'app/web/firebase-messaging-sw.js');
const required = [
  'FIREBASE_API_KEY',
  'FIREBASE_MESSAGING_SENDER_ID',
  'FIREBASE_PROJECT_ID',
  'FIREBASE_WEB_APP_ID',
  'FIREBASE_WEB_VAPID_KEY',
];
const values = Object.fromEntries(required.map((key) => [key, String(process.env[key] ?? '').trim()]));

if (required.some((key) => !values[key])) {
  await rm(target, { force: true });
  console.log('Firebase Web Push is disabled: configure all FIREBASE_WEB_* public app values to enable it.');
  process.exit(0);
}

const optional = {
  FIREBASE_AUTH_DOMAIN: String(process.env.FIREBASE_AUTH_DOMAIN ?? '').trim(),
  FIREBASE_STORAGE_BUCKET: String(process.env.FIREBASE_STORAGE_BUCKET ?? '').trim(),
  FIREBASE_MEASUREMENT_ID: String(process.env.FIREBASE_MEASUREMENT_ID ?? '').trim(),
};
const config = { ...values, ...optional };
let source = await readFile(template, 'utf8');
for (const [key, value] of Object.entries(config)) {
  source = source.replaceAll(`__${key}__`, JSON.stringify(value).slice(1, -1));
}
if (/__[A-Z0-9_]+__/.test(source)) throw new Error('Firebase web service worker template has unresolved placeholders.');
await writeFile(target, source, 'utf8');
console.log('Firebase Web Push service worker configured from public Firebase app values.');
