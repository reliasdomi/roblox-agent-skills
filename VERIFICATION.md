# Local verification record

Date: 2026-10-13. Assembly and checks were offline. No commits, branches, pushes,
GitHub repository creation, Studio registration, emulator start or live upload occurred.

## Verification status

- **Verified**: `tools/check.sh` exited 0 against all twelve skill folders; each
  entrypoint is below 200 lines. Lua tests load the shipped templates.
- **Verified**: validator rejection tests mutated and restored an entrypoint for seven
  private-content markers, a missing verification heading, incorrect name, empty or
  oversized description and malformed frontmatter. Every rejection exited nonzero;
  the restored repository passed.
- **Verified**: the injected-normalizer snapshot test failed against the pre-fix
  generalized adapter, then passed after deep snapshot/default isolation was added.
- **Verified**: temporary broken variants of duplicate receipt detection, revision
  fencing, click postcondition verification and pacing constants all exited nonzero
  in their relevant suites/simulation; the files were restored before the final gate.
- **Automated only**: platform behavior in sessions, receipts, passes and helper tests.
  Python transport, publish and adb tests use local doubles; no network was used.
- **Unverified**: live DataStore/purchases, fresh MCP registration, Roblox in-app
  emulator input, multi-touch, publishing and a new game's user/earnings metrics.

The repository had no initial commit, so no Git base build existed for this kit.
Source pipeline suites were generalized from already exercised owned modules.
New helper checks use failure injection; broken-variant checks above establish
sensitivity without claiming a live engine result.

## Public-content review

The complete repository was searched, including hidden files outside Git metadata.
No private machine paths, source-game names, personal email addresses or private-name
markers remained. The only permitted username hits were in README/LICENSE. No
network-shell installer commands were found. Two plain-HTTP links remain solely in
the verbatim Apache license; both were read and identify the license itself. Skills
and executable helpers do not use them for requests.

Third-party code/installers were never executed. MIT copyright/permission notices,
the full Apache license and complete upstream NOTICE are retained. Unlicensed
sources contribute no text, code or close paraphrase.

## Final gate output

Command: `tools/check.sh`. Exit status: **0**.

```text
validate: OK
== skills/roblox-datastore-sessions/scripts/test_data.lua
PASS: Example defaults, missing fields, 46 invalid profiles, version, unknown keys, isolated tables, injected defaults/normalize, retry timing, memory isolation, isolated selftest, released references
== skills/roblox-datastore-sessions/scripts/test_lifecycle.lua
PASS: exit retry/recovery, absent-player close, suspended write timeout, late acknowledgment, bounded queue
== skills/roblox-datastore-sessions/scripts/test_normalizer.lua
PASS: injected normalizer snapshot isolation and constructor defaults isolation
== skills/roblox-datastore-sessions/scripts/test_session_integration.lua
PASS: existing profile preserves extras, UserIds and metadata
PASS: invalid profile and unknown envelope fail closed without overwrite
PASS: two real Data instances exclude busy admission and reject nil cancellation
PASS: idle profile can renew beyond two leases and expires fail-closed
PASS: atomic final saves/releases; old A cannot write after B releases
PASS: fixed operation handles lost acknowledgement and callback reevaluation
PASS: late claim response and late write acknowledgement never keep gameplay active
PASS: a locally lost session stays lost even when late ack has a live backend lease
PASS: 8 independent session integration scenarios; no Roblox services
== skills/roblox-datastore-sessions/scripts/test_session_lifecycle.lua
PASS: fixed ambiguous operation, deferred final, terminal result, independent users, deadline, real Data idle renewal/final release
== skills/roblox-datastore-sessions/scripts/test_session_policy.lua
PASS: historical blind callback reference loses confirmed progress
PASS: two servers exclusion, renewal and stale revision
PASS: callback reevaluation is pure and increments only once
PASS: conflicting commit between callback evaluations cancels stale operation
PASS: commit then lost acknowledgement retries idempotently
PASS: expiry and takeover fence old server before and after new release
PASS: historical duplicate never grants ownership or changes a new lease
PASS: generation fence rejects old acquire token after intervening lease is released
PASS: acquire callback reevaluation observes changed generation and cancels
PASS: lost acquire acknowledgement reuses token and expected generation
PASS: record and supplied profile tables remain isolated
PASS: invalid records and arguments cancel without throwing or mutation
PASS: revision and generation overflow fail explicitly
PASS: 13 deterministic session-policy scenarios; no Roblox services used
== skills/roblox-datastore-sessions/scripts/test_sessions.lua
PASS: stored profile preserves extensions, user IDs and metadata
PASS: idle heartbeats maintain ownership beyond two leases and pause/expiry block new work
PASS: atomic final write releases and new owner rejects delayed old write
PASS: pause survives clock rollback until a confirmed renewal
PASS: ambiguous operation remains fixed and callbacks may be reevaluated
PASS: uncached verification confirms final after lost acknowledgement and takeover
PASS: expired owner cannot write after takeover and later release
PASS: late claim response admits no playable profile
PASS: lost context never resurrects after a late successful response
PASS: nil cancellation is terminal; no claim defaults overwrite
PASS: ambiguous acquire retains token and expected generation across load retries
PASS: malformed verification envelopes fail closed without nested indexing errors
PASS: pending claim capacity rejects new users while preserving same-user retry
PASS: 13 session adapter scenarios + isolated selftest; no Roblox services
== skills/roblox-economy-sim/scripts/sim_economy.lua
Milestone                 No passes (s)   All passes (s) Baseline target
First token                       28.88             7.90 < 60 s
First earned upgrade             128.55            38.14 < 180 s
First reset                      698.14           119.25 600..900 s
Second reset                    1811.94           343.46 1.5..3 x first reset
Content complete               17357.24          8180.77 10800..28800 s
No passes: largest interval ratio, purchases 2.722x; levels 3.000x
No passes: tool_2@128.6s, tool_3@510.3s, tool_4@1197.4s, tool_5@2180.1s, tool_6@3636.1s, tool_7@7599.3s, tool_8@17357.2s
All passes: largest interval ratio, purchases 2.688x; levels 3.000x
All passes: tool_2@38.1s, tool_3@174.9s, tool_4@324.5s, tool_5@627.2s, tool_6@1348.3s, tool_7@3286.8s, tool_8@8180.8s
PASS: five baseline milestones and consecutive intervals <= 3x; all passes are a pacing comparison only
== skills/roblox-economy-sim/scripts/test_economy.lua
PASS: Catalog, level boundaries, integer rewards, tap cap, 128 modifier combinations, tool rejections, rebirth, offline, perform immutability, selftest
== skills/roblox-headless-tests/scripts/test_scheduler.lua
PASS: scheduler ordering, virtual waits, monotonic advance, worker failure
== skills/roblox-monetization/scripts/test_monetization.lua
PASS: durable receipts, rollback, duplicate, missing profile/product, ambiguity, exceptions, pass cache
== skills/roblox-remotes-security/scripts/test_limiter.lua
PASS: limiter burst, refill, isolation, rollback, invalid cost, cleanup
PASS: local stdio protocol, explicit target, tool errors, click postcondition
PASS: publish refusals, fixed host, redirect rejection, gate-before-upload; no network
PASS: public endpoint construction, identifiers, credential/redirect refusal; no network
PASS: device routing/quoting, invalid input/physical-target refusals; adb double only
PASS: validator rejects machine path
PASS: validator rejects private name
PASS: validator rejects personal mail marker
PASS: validator rejects private title joined
PASS: validator rejects private title spaced
PASS: validator rejects private title second joined
PASS: validator rejects private title second spaced
PASS: validator rejects missing verification heading
PASS: validator rejects wrong folder name
PASS: validator rejects empty description
PASS: validator rejects oversized description
PASS: validator rejects malformed frontmatter
PASS: validator restored, clean tree accepted
check: OK
```
