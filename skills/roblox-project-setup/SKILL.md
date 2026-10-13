---
name: roblox-project-setup
description: "Set up a Roblox source project with Rojo mapping, rokit tool pins, Selene and one gate; use before building or integrating a game from files."
---
# Project setup

## When to use
Use for a new source project or to reconcile file ownership with an existing Studio place.

## Rules
- Declare the source of truth per subtree. Assign one writer per script across files, Studio and MCP. Export and reconcile Studio-only changes before rebuilding.
- Keep authoritative services in server code, reusable pure logic in shared modules and UI/input in client code. Shared modules contain no secrets.
- Pin known installed versions in `rokit.toml`; do not guess version numbers or run an installer as part of this skill.
- The kit gate needs only Python 3, LuaJIT and POSIX shell. A game's Rojo build and Selene lint are separate installed-tool checks; missing tools are a failed or unexecuted check.

- Quarantine imported assets before enabling their scripts. Inspect numeric `require`, `loadstring`, `HttpService` and obfuscation; record a keep/quarantine/reject verdict.

## Procedure
1. Inventory the branch, dirty files, existing mapping, build artifact and owners. Do not initialize over unrelated work.
2. Use [layout.md](references/layout.md) to map `src/server`, `src/shared`, `src/client`. Keep the executable bootstrap outside the headless modules.
3. Record installed rokit/Rojo/Selene versions, then pin those reviewed versions. Add `selene.toml` with `std = "roblox"`.
4. Make one project gate run lint, Rojo build, actual module tests and pacing simulation, in that order; stop on any failure. Keep artifacts out of source.
5. Inspect the generated hierarchy. A successful build does not prove a running experience.

## How to verify
Run the gate from the project root, record tool versions and artifact path/hash. Inspect the mapping for duplicate bootstraps and accidental client exposure. After syncing, inspect Studio for overwritten edits and unmanaged Instances.

## Verification status
- **Verified**: the source pipeline gate ran; this kit's gate runs locally.
- **Unverified**: a new project's Rojo mapping, Studio hierarchy and pinned tool versions until checked in that project.
