---
name: roblox-monetization
description: "Implement durable idempotent product receipts, server-side pass ownership and a truthful shop; use when adding Robux purchases or reviewing grants and save failures."
---
# Monetization

## When to use
Use before a product or pass can grant anything. Read [policy-and-observations.md](references/policy-and-observations.md) for dated official rules and API observations.

## Rules
- Register one server `MarketplaceService.ProcessReceipt` callback. Inject decisions mapped to `Enum.ProductPurchaseDecision.PurchaseGranted` and `Enum.ProductPurchaseDecision.NotProcessedYet`.
- Store `PurchaseId` in the same profile write as the grant. A duplicate is acknowledged only from a confirmed durable profile. Never grant inside `UpdateAsync`.
- Save failure rolls back the visible grant. An ambiguous write retains its fixed snapshot/operation and blocks other profile mutations until reconciled; never autosave a rollback over an ambiguous committed grant.
- Do not evict receipt IDs by an arbitrary FIFO cap. Design a durable deduplication strategy before storage growth becomes a problem; a dropped ID permits a replay grant.
- Query display prices at runtime with `GetProductInfoAsync`, wrapped in `pcall`. Missing/invalid IDs or failed lookup disable the purchase with a clear unavailable state. Never change prices through this kit.
- Server pass checks use `UserOwnsGamePassAsync`. Cache confirmed results per session; failures deny the perk temporarily and remain retryable. Recheck after a server purchase-finished event and clear cache on leave.
- Use non-random purchases by default. Paid randomness requires a successful policy check, restrictions enforced before prompting, disclosed numerical odds and a server roll persisted before reveal.

## Procedure
1. Define server-owned catalog entries and pure grant functions. Client prompts do not grant.
2. Adapt [Monetization.lua](scripts/Monetization.lua), supplying profile lookup, the session adapter, grant catalog, decisions and a mutation-block hook.
3. Serialize **all** gameplay, autosave, heartbeat, departure and purchase writes with one profile owner. The pending receipt snapshot must settle before a final save; integrate its retry/drain with shutdown.
4. Wrap the registered receipt callback in `pcall`; exceptions return `NotProcessedYet`. Never acknowledge based on the prompt-finished event. Read [integration.md](references/integration.md) before wiring retries or shutdown.
5. For one-time pass bonuses, persist a grant marker with the benefit. Restoring an already owned pass on join must not repeat a timed bonus. Revocation/revalidation needs an explicit entitlement policy.
6. Exercise the receipt/pass matrix, then test with MarketplaceService in a dedicated test experience before claiming live purchases work.

## How to verify
`luajit skills/roblox-monetization/scripts/test_monetization.lua` loads the shipped adapter and real bundled Data template. It checks duplicate receipts, absent profiles, unknown products, failed saves, exceptions, lost acknowledgements, grant exceptions, retry identity and pass cache recovery. The candidate-copy strategy leaves the gameplay profile unchanged on failure, providing rollback without exposing an uncommitted benefit.

## Verification status
- **Verified**: the bundled local receipt/pass test executes.
- **Automated only**: receipt persistence and pass ownership use doubles, never live purchases.
- **Verified**: dated shop observations were read from Roblox public APIs in source research, not from in-game shops.
- **Unverified**: live payments, refund handling, policy-service integration and conversion for a new game.
