# Reservation and integration sheet

| Session | Source revision | Reserved write paths | Read-only contract | Artifact path | State |
|---|---|---|---|---|---|
| planner | recorded revision | contracts + integration bootstrap | design | per-session output | active |
| builder A | same reviewed base | explicit server modules/tests | planner contract | per-session output | active |
| builder B | same reviewed base | explicit client modules | planner contract | per-session output | active |

A state is workflow metadata, not a verification label. Use one owner per path even
if two builders believe their edits are disjoint. Amend reservations centrally before
ownership changes. Keep the sheet in the working project; do not inject installed skill
instructions into agent configuration files.

The planner prepares worktrees using the project's authorized branch/worktree policy.
Do not bypass a "no branches" or fixed-worktree instruction. If worktrees cannot be
created within scope, serialize conflicting work rather than sharing an unsafe checkout.

Integration order: contracts/shared data, persistence, economy, server handlers,
monetization, client UI, automation. Adapt the order to actual dependencies. Review:

- one service/remote/bootstrap owner; no double bindings;
- matching input/output contracts and authoritative values;
- no secrets/client-trusted money or cross-profile writes;
- snapshots and receipt serialization respect the save lifecycle;
- no uncontrolled network, installers or broad rewrites;
- tests load integrated source, not a fixture-only copy;
- artifacts regenerated from the combined source, not a builder's stale build;
- local, engine, device and release evidence remain separate.

Run the combined gate serially. Compare failures to the base with the same setup.
A failure present on base is reported explicitly; it is not a green acceptance check.
Builders hand off diffs/files without commits. The planner may stage selected owned
changes or publish only when the user's separate authorization covers those actions.
