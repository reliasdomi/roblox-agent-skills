# Builder brief: SESSION-ID

Planner: ROLE. Builder: ROLE. Source revision: REVIEWED-REVISION.
Worktree: authorized location supplied by planner.

## Scope

Write paths: explicit files/directories.
Read-only inputs: contracts, design, catalog, baseline tests.
Forbidden paths: planner-owned contracts, other reservations, external workspaces.

## Task

Implement the assigned feature against these exact signatures and message schemas.
Identify the authoritative owner and fail-closed behavior for unavailable data.
List every required client request and server response, where relevant.

## Completeness contract

Done means:
- All assigned behaviors exist, including errors/cleanup and disabled states.
- Tests load the actual implementation and cover the specified invariants.
- The assigned gate exits zero, or an out-of-scope blocker has explicit evidence.
- The final diff stays within reserved paths; needed contract amendments are reported.
- No placeholder is presented as a finished feature.

## Verification loop

Run the project gate after each implementation block and before finishing.
A new regression test must fail on the base implementation and pass on the change.
Record both commands/results; distinguish a new-module exception explicitly.
Only run Studio, emulator or external-service checks when authorized by this brief.

## Follow-through

Make routine implementation decisions within scope and document them.
Complete the authorized work; do not stop at a recommendation or a partial scaffold.
When a signature is inadequate, implement the stated contract where safe and report
its precise limitation. Do not change a planner-owned file yourself.

## Action boundaries

No commits, branches, pushes, publication or unrequested dependencies.
No edits outside the reserved paths; no network unless explicitly authorized.
Do not rewrite working systems unrelated to this feature.

## Final handoff

Changed files and their responsibilities; contract/message coverage; test commands and
results; base/new evidence; integration requests; decisions; runtime/device gaps.
Use `Verified`, `Automated only`, `Unverified` per item, naming what was observed.
