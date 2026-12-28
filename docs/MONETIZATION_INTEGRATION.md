 > **Historical / not active:** This document describes a proposed older Node.js AdMob SSV integration. It is not part of the current Flutter + Supabase runtime. Rewarded-ad rewards remain disabled until a trusted server-side verification flow is implemented and tested; do not deploy `backend/` or configure a Node API from this document. Current architecture and deployment instructions are in `README.md` and `docs/DEPLOYMENT.md`.

# Monetization and ad safety — AL ABQARI

## Advertising now integrated (Android)

Google Mobile Ads 9.3.0 is wired for:
- Optional rewarded video for Hint 2.
- A capped interstitial at natural level transitions (one after every five completed levels).
- UMP consent update and privacy-options entry point.
- Server-side verification (SSV) before the production Hint 2 unlock is accepted.

Ads remain disabled by default. To enable a production Android build, configure these Codemagic variables:
- `ENABLE_ADS=true`
- `ADMOB_APP_ID=ca-app-pub-...~...`
- `ADMOB_REWARDED_AD_UNIT_ID=ca-app-pub-.../...`
- `ADMOB_INTERSTITIAL_AD_UNIT_ID=ca-app-pub-.../...` (optional)

Set `ADMOB_REWARDED_AD_UNIT_ID` to the same rewarded unit in the Backend environment. Configure the AdMob rewarded unit to return reward item `hint_two` and reward amount `1`. Configure its SSV postback URL as:
`https://YOUR_API_DOMAIN/api/v1/ads/ssv`

The server validates the ECDSA signature using Google's rotating public keys and checks the session, unit ID, reward label, amount, timestamp and one-use transaction ID. In release builds, the client does not unlock Hint 2 from the local SDK callback; it waits for the verified Backend receipt. Debug builds always use Google's test rewarded/interstitial units.

Ads are initialized only after an authenticated adult player profile is active. Guest and child profiles do not initialize UMP or request ads. The ad service is Android-only in this release; Web keeps the gameplay available and never displays this mobile SDK.

Before enabling production ads:
1. Add the actual app and ad units to AdMob.
2. Publish the required UMP privacy messages for the intended countries.
3. Enable SSV for the rewarded unit and test the callback.
4. Add your production IDs to Codemagic and Backend as described above.
5. Review Google Play target audience, Families requirements, Data safety and privacy policy disclosures.

Test IDs must never be used to measure revenue. No ad SDK call should create coins or XP directly on the client.

## In-game shop

Migration `0011_engagement_competition_hints.sql` adds coin-only cosmetic products. These consume earned virtual coins; they do not collect money and do not represent a Google Play purchase.

## Real-money payments and subscriptions (not enabled)

No real-money billing or subscription provider is connected. The existing purchase and subscription schema is only a data foundation. Do not enable `ENABLE_PAYMENTS` or `ENABLE_SUBSCRIPTIONS` until:
- A payment provider and product IDs are selected.
- The Backend verifies purchase receipts and provider webhooks.
- Duplicate transactions, restores, renewals, refunds, grace periods and revocations are handled idempotently.
- Store disclosures and parental approval requirements are implemented and tested.

Never put a service-role key or purchase verification secret in Flutter, Web, or the Admin browser.
