---
name: roblox-datastore-sessions
description: "Implement session-locked profiles, idempotent writes, heartbeat renewal and final-save shutdown; use when player progress must survive overlapping servers and save failures."
---
# Session-locked saves

## When to use
Use for persistent player profiles, rapid rejoin, departure and shutdown. Templates are a starting point for integration, not proof of live DataStore behavior.

## Rules
- Admit gameplay only after a confirmed lease and validated profile. A failed read is not a new player; never save fallback defaults over unknown data.
- Every acquisition retains one unique token and its expected generation across ambiguity. Every write retains its ID, revision and deep snapshot until resolved.
- `UpdateAsync` transforms are pure: no grants, analytics, waits or mutable game state inside the callback.
- Renew idle sessions before expiry. Pause new mutations near the safety margin; terminal expiry stays lost even after a late response.
- Write the final profile and release the lease in one transform. Do not release first and save later.
- Unknown serializable profile extensions survive. Invalid schema versions fail closed; migrations require an explicit game-specific normalizer.
- The template's depth/entry and queue bounds are local safeguards, not Roblox platform limits. Consult [DataStore documentation](https://create.roblox.com/docs/cloud-services/data-stores).

## Procedure
1. Copy [SessionPolicy.luau](scripts/SessionPolicy.luau), [Data.luau](scripts/Data.luau), [SaveLifecycle.luau](scripts/SaveLifecycle.luau) and [Defaults.luau](scripts/Defaults.luau) into one server module folder.
2. Replace the generic defaults. Inject the actual store, UTC clock, unique ID generator, wait and uncached read options into `Data.new`. Supply `normalize` for nested semantic validation and migrations.
3. Follow [wiring.md](references/wiring.md) for admission, independent save workers, idle heartbeat and `BindToClose`.
4. Before yielding to a save, deep-copy the whole profile. Freeze gameplay for departure and final snapshot capture. Block same-user reentry while an old worker is pending.
5. Retain ambiguous operations and absent-player records; retry the same operation. Report timeout as pending/failure, not cancellation or success.
6. Run all bundled session/data/lifecycle suites, then integrate and exercise controlled staging failure scenarios.

## How to verify
Run `tools/check.sh` from the kit root. Suites load the bundled modules and test ownership exclusion, stale writes, generation fences, repeated transforms, lost responses, malformed data, metadata preservation, injected defaults/normalizers, deep copies, final release, suspended writes and worker deadlines.
A schema normalizer must validate nested inventory, receipts and funnel contents for its particular game; the generic normalizer checks serialization and top-level types only.

## Verification status
- **Verified**: bundled LuaJIT suites execute against these templates; source suites were run.
- **Automated only**: session locking, DataStore reconciliation and shutdown behavior use local doubles.
- **Unverified**: cross-server live contention, request throttling and Roblox shutdown deadlines.
