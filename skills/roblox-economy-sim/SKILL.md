---
name: roblox-economy-sim
description: "Model and gate incremental-game pacing with pure economy functions and virtual player simulations; use before tuning rewards, upgrade costs, resets or offline income."
---
# Economy pacing simulation

## When to use
Use to catch stalled progression, runaway multipliers and discontinuities before a Studio playtest.

## Rules
- Define measurable targets before tuning: first earned resource, first upgrade, first reset, later reset and content completion.
- Prices in the example are earned-token costs. Never treat simulation constants as Robux prices or platform benchmarks.
- Inputs are validated server profiles, entitlement context and supplied time. Reward functions are pure; only explicit apply/buy/reset functions mutate.
- Model the player policy: tap count, action delay, upgrade choice, reset timing, idle time. Run baseline and premium scenarios separately.
- A missed milestone or consecutive interval jump must exit nonzero. Interpolate threshold crossings within an action so multiple levels do not create artificial zero-length intervals.
- Reset interval comparisons when a reset starts a new curve; do not compare unrelated progression epochs.

## Procedure
1. Adapt [Contract.luau](scripts/Contract.luau), [Catalog.luau](scripts/Catalog.luau) and [Economy.luau](scripts/Economy.luau) to the game. Keep one economy implementation used by server and simulation.
2. Write product-specific targets in [sim_economy.lua](scripts/sim_economy.lua). Example targets are design decisions, not observed retention guarantees.
3. Test integer rewards, exact thresholds, modifier combinations, rejected purchases leaving state unchanged and offline caps in [test_economy.lua](scripts/test_economy.lua).
4. Run the simulation and inspect milestone times, purchases and worst interval ratios. Adjust one curve at a time; rerun the complete gate.
5. Add slower-input and idle/return player policies before relying on the curve for a mobile game.

## How to verify
`tools/check.sh` runs the actual module test and simulation. The shipped baseline targets are first token under 60 seconds, first upgrade under 180, first reset at 600–900, second reset at 1.5–3 times the first elapsed time, completion at 10800–28800. Consecutive level/purchase intervals must stay within 3 times the prior interval. These are example acceptance values only.
Read [interpretation.md](references/interpretation.md) before turning a timing result into a product claim.

## Verification status
- **Verified**: the source economy suite/simulation and generalized bundled suite/simulation ran.
- **Automated only**: pacing under the modeled player policy and injected entitlements.
- **Unverified**: enjoyment, retention, live purchasing or actual mobile action speed.
