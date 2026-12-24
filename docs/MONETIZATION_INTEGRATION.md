# Commercial integrations — AL ABQARI

The first launch build does not initialize a payment, advertising, or subscription SDK. This is deliberate: no provider has been selected or configured, and an unverified client callback must never add coins, remove ads, or unlock a subscription.

## Prepared backend/data model

The Supabase schema already includes:

- `store_products`: product catalog and provider product IDs.
- `purchases`: unique provider transaction IDs, verification state, and refund/revocation states.
- `subscriptions`: provider subscription ID, renewal period, grace period, cancellation and revocation states.
- `wallet_transactions`: idempotent wallet ledger.
- `player_wallets`: authoritative balances.

Client roles cannot write purchase, subscription, wallet, or wallet-ledger rows. The Node API uses the server-only Supabase service key. Never add that key to Flutter, Web, GitHub Actions artifacts, or the administration browser.

## Enablement sequence later

1. Choose the billing provider and identify Google Play product IDs and the web provider's product IDs.
2. Create products in `store_products` with stable `product_key` values and provider-specific IDs in `platform_product_ids`.
3. Add the provider's receipt verification and webhook secret to the Node hosting environment only.
4. Implement the provider adapter in `backend/src/billing/` and verify purchase tokens against the provider API before any entitlement is granted.
5. Make purchase processing idempotent using provider transaction IDs and wallet transaction idempotency keys. Handle restore, renewal, grace period, cancellation, refund and revoke events.
6. Add the selected client SDK only after the backend verification path is deployed and tested in sandbox.
7. For ads, select an SDK that supports the intended child/family audience, implement consent and age-appropriate ad controls, and keep personalized ads disabled for child profiles unless an approved lawful consent flow explicitly permits them.
8. Enable `ENABLE_PAYMENTS`, `ENABLE_SUBSCRIPTIONS`, or `ENABLE_ADS` only after provider configuration, privacy disclosures, store review, and end-to-end sandbox tests pass.

## Build flags

All flags default to `false`. They are passed as Dart compile-time defines only to control UI visibility. They are not security controls and do not grant products, currencies, or premium access.

| Flag | Default | Purpose |
|---|---:|---|
| `ENABLE_PAYMENTS` | `false` | Show purchase entry points after a provider is integrated |
| `ENABLE_SUBSCRIPTIONS` | `false` | Show subscription entry points after receipt/webhook verification is integrated |
| `ENABLE_ADS` | `false` | Show ad placements only after consent and SDK integration are complete |

No provider SDK is bundled in this release candidate, so the build remains free of unused billing/ads dependencies.
