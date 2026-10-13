# Private process configuration

Required for staging: `ROBLOX_STAGING_UNIVERSE`, `ROBLOX_STAGING_PLACE`.
For production: `ROBLOX_PRODUCTION_UNIVERSE`, `ROBLOX_PRODUCTION_PLACE` plus
`OPEN_CLOUD_CONFIRM=publish-production` after the owner explicitly authorizes it.

Credential lookup: `ROBLOX_OPEN_CLOUD_KEY`, otherwise the OS keychain service
`roblox-open-cloud-staging` or `roblox-open-cloud-production`. These are generic names;
provision outside the repository using the OS UI. On systems without the macOS
`security` command, inject the key from the platform's secret store into the process
environment. Never put it into an environment file, repository settings or CLI argument.

Run from the **game repository**, not this kit. The helper runs that game's
`tools/check.sh` and uploads the supplied build artifact. It does not invoke Rojo,
install tools or create a place. Ensure the gate generates the reviewed artifact.
Staging still uploads a Published version to a **dedicated staging place**; it is not
a dry run. A returned version is upload evidence, not gameplay or release acceptance.

The endpoint is fixed to Roblox's API host. Redirects are refused, including redirects
back to that host. No host override is read. HTTP conflicts are reported once and are
not retried automatically; inspect Studio ownership before deciding to retry.
A timeout or malformed response can leave upload outcome uncertain: inspect the target
version first so a retry does not publish the same artifact twice.

Reference: [place publishing](https://create.roblox.com/docs/cloud/open-cloud/usage-publishing-places).
This reference was not refreshed during offline assembly. The source script's refusal
paths were run, but upload and permissions remain `Unverified`.
