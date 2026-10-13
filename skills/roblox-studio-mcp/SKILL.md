---
name: roblox-studio-mcp
description: "Drive Roblox Studio's built-in MCP over local stdio with explicit targets, read-before-edit and state-based playtests; use when an agent needs engine or UI evidence."
---
# Studio MCP

## When to use
Use for inspecting an open place, editing within authorized paths, and checking behavior in the engine. Consult the installed tool schemas; tool availability can differ by Studio version.

## Rules
- Keep MCP local over stdio. Do not expose it through network listeners or tunnels.
- Preflight lists studios and selects the intended place/context. Supply `studio_id` on every targeted call; listing studios is the sole discovery exception. Never silently select the last window.
- Read scripts and hierarchy before editing. Stop play mode before source edits. Respect the source-of-truth owner and synchronize authorized changes back to files.
- State changed paths, expected effect and undo before mutation. Bulk deletion and playtests that write persistent data require explicit authorization for those effects.
- A click response can report success without firing `Activated`. A click passes only when the intended client/server postcondition changes.
- Screenshots can be stale or black when Studio is minimized. Measure `AbsoluteSize`, `AbsolutePosition`, `Visible`, ancestor visibility and hit-test overlap; inspect both server and client console output.

## Procedure
1. Enable the built-in server using the installed Studio UI. Consult [Studio MCP](https://create.roblox.com/docs/studio/mcp); registration in a fresh agent session is not established by this kit.
2. Start [studiomcp.py](scripts/studiomcp.py) with an explicitly supplied local executable command. List tools and their schemas, list studios, inspect state, then select the target.
3. Use [drive.py](scripts/drive.py) with an explicit studio ID. Re-list after starting/stopping play or multiplayer: client/server windows can have different IDs.
4. Build a short reproducible scenario: initial state, action, authoritative expected change, console checks and cleanup. Rank falsifiable hypotheses if it fails.
5. Use [ui-probe.md](references/ui-probe.md) to measure UI and calibrate coordinates. Close obstructing menus; verify the resulting state after each action.
6. Stop play and remove tagged fixtures/logs. Record target, mode, build, timestamp, action, measurements and unexecuted cases.

## How to verify
Run the bundled Python protocol/driver test locally. A live loop must start play, wait for state, perform input, assert a postcondition, inspect both outputs, capture evidence and stop. Read-only probes and successful transport responses do not prove player input.

## Verification status
- **Verified**: source pipeline observed MCP clicks reporting success without activation.
- **Automated only**: bundled stdio protocol and scenario-driver checks use local doubles.
- **Unverified**: built-in MCP registration in a fresh agent session, current tool schema compatibility and this generalized client against live Studio.
