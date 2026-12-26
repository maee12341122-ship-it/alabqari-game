# AL ABQARI API

Trusted Node.js API for authenticated parents, player ownership, online attempt sessions, server-side scoring, wallet rewards, progress reads, and guest-progress claims.

## Local run

```bash
cp .env.example .env
# Fill SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY on the server only.
npm install --no-audit --no-fund
npm test
npm start
```

The API requires Node.js 22+. Deploy using the supplied Dockerfile or a Node 22 process manager. Set `CORS_ORIGINS` to the exact published web-app and admin origins; do not use `*` in production.

## Routes

- `GET /api/v1/health` — liveness endpoint.
- `POST /api/v1/attempts/start` — authenticated; creates a two-hour session bound to an owned player and a published level.
- `POST /api/v1/attempts/submit` — authenticated; loads canonical level content, evaluates the answer server-side, then calls the restricted `record_level_attempt` transaction.
- `POST /api/v1/sync/claim-guest` — authenticated; merges best score/stars/completion only. It intentionally does not import guest coins or XP.
- `GET /api/v1/progress/:playerId` — authenticated; reads progress and wallet only for a player owned by the caller.
- `DELETE /api/v1/account` — authenticated and verified-email only; requires a fresh authentication event (10-minute window) and verified email, deletes the caller through Supabase Auth Admin, records an audit event, and prevents deletion of the final active platform owner. Migration `0032` preserves only the minimal purchase ledger while nulling its account link and clearing the raw provider payload before Auth deletion.

## Security model

The service-role key exists only in the backend deployment secret store. The app uses the publishable key and Supabase RLS. The backend validates the Supabase access token with `auth.getUser`, checks parent/player ownership on every player route, validates request schemas, rate-limits writes, and derives score/rewards from stored level content. The database RPC is executable only by `service_role`.

Memory result validation checks the completion summary and server-issued session duration; no client-only game can provide cryptographic proof of every physical tap. Treat platform abuse monitoring and anomaly review as ongoing production controls.

## Not enabled in this release foundation

Google Play receipt/subscription verification, ad mediation/consent, and web payment provider callbacks are not wired. Database tables and product catalogue support are present, but no purchase or ad reward is granted by this API. Do not activate store products or publish child-directed ads until provider verification, child-safety consent, and platform policy checks have been completed.
