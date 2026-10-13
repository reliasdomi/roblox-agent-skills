---
name: roblox-multi-agent-build
description: "Coordinate planner and builder sessions with owned contracts, path reservations, isolated worktrees and review gates; use when several agents build a Roblox game concurrently."
---
# Planner and builder sessions

## When to use
Use when parallel work has been requested or authorized. This skill does not itself authorize spawning sessions, making commits or publishing.

## Rules
- The planner owns the contracts document and shared contract/catalog boundaries. Builders implement the assigned signatures; they report needed contract changes instead of editing them.
- Reserve paths per session before edits. One writer per script includes Studio, Rojo and MCP. Integration paths also need an owner.
- Builders never commit, create branches, push or publish. The planner reviews changes and performs only separately authorized integration/release actions.
- Use separate planner-prepared worktrees when parallel changes can overlap. Keep runtime/build outputs local to each worktree; do not share scratch artifact names.
- Match working code's style and preserve stricter checks. Preferred patterns do not authorize unrelated rewrites.
- A green local gate is not engine, device or release acceptance. Report evidence per item using the three kit labels.

## Procedure
1. Planner inventories source revision, dirty owned paths, worktrees, contract and known baseline failures. Establish artifact provenance and source of truth.
2. Planner writes the contract: signatures, message schemas, profile fields, authoritative owners and error outcomes. Reserve every builder's write paths in the session sheet.
3. Prepare isolated worktrees only within authorized locations. Give each builder [brief-template.md](references/brief-template.md), including read-only inputs and forbidden paths.
4. Builders implement the full completeness contract, run the requested verification loop, inspect their diff and return changed files, evidence and requested contract amendments. They do not edit beyond reservations.
5. Planner resolves contract requests centrally, reviews each diff for privacy/authority/scope, integrates in dependency order and runs the full gate serially on the combined source.
6. Check actual runtime/device scenarios appropriate to the change. Record blocked checks and obtain separate publication authorization if needed.

## How to verify
Read [review-and-reservations.md](references/review-and-reservations.md). Confirm that each changed path has one owner, signatures agree, tests load integrated modules and artifact hashes correspond to that integrated source. Base-versus-new regression evidence is separate from a final combined gate.

## Verification status
- **Verified**: source briefs used planner-owned contracts, path scopes, completeness contracts and gate loops.
- **Automated only**: integrated logic can be checked by the project gate.
- **Unverified**: this kit's orchestration in a fresh set of sessions, conflict-free integration and release acceptance for a new game.
