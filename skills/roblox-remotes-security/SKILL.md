---
name: roblox-remotes-security
description: "Define server-authoritative remote contracts, validate requests cheaply and rate-limit abuse; use when adding client requests or investigating exploits and desynchronization."
---
# Remote security

## When to use
Use for every client-to-server action that changes money, inventory, progress, eligibility or shared world state.

## Rules
- Clients request actions and display server results. They never send trusted balances, prices, grants, ownership or completion claims.
- A single server owner performs each mutation. Validate again after any yield if player, character, ownership or state could have changed.
- Reject in order: limiter; argument count/types; finite numbers/ranges; exact keys and allowlists; Instance class/ancestry/ownership; current session/state/cooldown; server-observed geometry; then expensive work and mutation.
- Never accept arbitrary module IDs, callback names or paths for mutation. Secret-looking remote names are not authorization.
- Send private state only to its owner. Broadcast only public world facts. Cosmetic prediction never pays rewards.

## Procedure
1. Write a contract row: remote, direction, payload, authoritative owner, rejection conditions, recipients and disappearance behavior.
2. Inject a monotonic clock into [TokenBucket.lua](scripts/TokenBucket.lua). Bound capacity/refill for the intended gameplay, not a claimed platform limit. Use one bucket per player; call `forget` on leave.
3. Extract pure payload/state validators for headless tests; use the same handler boundary in Studio fixtures.
4. Run [abuse-matrix.md](references/abuse-matrix.md), including two clients when available.
5. Remove temporary fixtures and tagged debug logs; record unexecuted cases.

## How to verify
Run `luajit skills/roblox-remotes-security/scripts/test_limiter.lua` for limiter burst, refill, clock rollback and cleanup. Separately inspect authoritative state after malformed and concurrent requests in Server & Clients. Bound diagnostics so spam cannot create unbounded logs.

## Verification status
- **Verified**: bundled token-bucket test executes locally.
- **Automated only**: headless boundary and limiter behavior.
- **Unverified**: multi-client abuse, replication scope and geometry in a running game until exercised.
