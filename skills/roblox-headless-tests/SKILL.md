---
name: roblox-headless-tests
description: "Test Roblox game logic without Studio using LuaJIT, injected services, virtual time and fault-injected stores; use for pure modules and persistence regressions."
---
# Headless logic tests

## When to use
Use when the question can be answered by logic, ordering or failure handling without rendering, physics or real platform services.

## Rules
- Testable modules use Lua 5.1 syntax: no type annotations, compound assignment, `continue`, interpolated strings, generalized iteration or Luau expression syntax. Use `pairs`/`ipairs`.
- Inject store, UTC clock, monotonic clock, wait, spawn and ID generator. Keep `game:GetService` in the Roblox bootstrap.
- Load the shipped module with `dofile` or a small `setfenv` adapter for ModuleScript `require`; never test a rewritten implementation.
- A new regression test must fail on the base build and pass on the changed build. Record both results. For a new module with no base, record that exception and demonstrate a relevant broken variant fails.
- A skipped check remains `Unverified`. A fake platform service supports `Automated only` platform claims even when the local harness itself is `Verified`.

## Procedure
1. State the invariant and the observable failure, before writing the assertion.
2. Isolate the pure module. Supply deterministic IDs and separate clock domains.
3. Use [Scheduler.lua](scripts/Scheduler.lua) for yielding workers; it orders equal-time tasks deterministically and limits runaway execution.
4. For persistence, read [fault-matrix.md](references/fault-matrix.md). The session skill bundles a fake store that exercises callback repetition, interleaving and lost acknowledgements.
5. Run the new scenario against base and changed source; run the complete project gate.
6. Report the exact assertion, input, module loaded, command and evidence boundary.

## How to verify
`luajit skills/roblox-headless-tests/scripts/test_scheduler.lua` from the kit root checks virtual-time scheduling and error propagation. Persistence tests must assert the stored record as well as the local return value.

## Verification status
- **Verified**: LuaJIT suites and virtual-time harness execute locally; the source pipeline suites were run.
- **Automated only**: platform-service behavior represented by doubles.
- **Unverified**: engine scheduling, rendering, touch, network ownership and live throttling.
