---
name: roblox-open-cloud-publish
description: "Prepare and perform guarded Roblox Open Cloud place uploads with a local gate, protected keys and staging default; use only when publishing is explicitly authorized."
---
# Guarded Open Cloud publishing

## When to use
Use to prepare a reviewable upload, or to perform one after the user authorizes that target. Installing this skill does not authorize publishing.

## Rules
- Default to a dedicated staging place. Production requires explicit user authorization **and** `OPEN_CLOUD_CONFIRM=publish-production`. The variable records authorization; it does not substitute for it.
- Keys come from `ROBLOX_OPEN_CLOUD_KEY` or an OS keychain. Never store keys in files, command arguments, screenshots or logs. Use least-privilege target permissions.
- Upload only to the fixed `https://apis.roblox.com` API host. No environment variable can replace it. Do not follow redirects carrying the key.
- Run the game gate before opening the artifact or uploading. Reconcile all Studio-only changes first: uploading a source build can overwrite them.
- Do not create experiences, change prices or infer success from HTTP transport alone. Capture the returned version number and artifact hash.

## Procedure
1. Identify the exact reviewed source and artifact, pending Studio edits and target permissions. Read [configuration.md](references/configuration.md).
2. Set private target IDs in the process environment, never the public kit. Set the key through the environment or a generic keychain entry.
3. From the game root, invoke [publish.sh](scripts/publish.sh) with `--artifact build/example.rbxlx`. It calls [publish.py](scripts/publish.py), defaults to staging and runs `tools/check.sh` before upload.
4. For an authorized production upload, select `--target production` and set the explicit confirmation variable. Keep staging and production credentials/places separate.
5. On a conflict, inspect whether Studio/collaborative editing holds the place open; reconcile and close the affected target before a deliberate bounded retry. Do not repeatedly overwrite blindly.
6. Record artifact SHA-256, source revision/dirty state, target label and returned version; then check the target in Studio/Roblox if authorized.

## How to verify
Run local refusal tests for missing/invalid IDs, missing credentials, production without confirmation, failed gate and redirected requests using doubles. Syntax and refusal tests cannot prove upload permissions or a successful live publish.

## Verification status
- **Verified**: source publish-script refusals were tested; no upload ran.
- **Automated only**: bundled refusal, failed-gate and redirect-rejection tests.
- **Unverified**: publishing through Open Cloud, live response/version handling and target permissions.
