# Minimal mapping and tool boundary

```text
project/
  default.project.json
  rokit.toml
  selene.toml
  src/server/Main.server.luau
  src/server/Logic.luau
  src/shared/Contract.luau
  src/client/Main.client.luau
  tools/check.sh
  tools/test_logic.lua
```

```json
{
  "name": "ExampleGame",
  "tree": {
    "$className": "DataModel",
    "ServerScriptService": { "Server": { "$path": "src/server" } },
    "ReplicatedStorage": { "Shared": { "$path": "src/shared" } },
    "StarterPlayer": { "StarterPlayerScripts": { "Client": { "$path": "src/client" } } }
  }
}
```

Read the actual mapping rather than assuming this example preserves a pre-existing place.
Rojo synchronizes supported Instances, properties and source described by the mapping.
It does not save player DataStore records, publish an experience, create products or passes,
or make unmapped Studio edits part of the source repository. Runtime-created Instances
are execution results; they are not automatically exported to source files.

Before adopting the example, check [Rojo sync details](https://rojo.space/docs/v7/sync-details/)
and the installed version. Use [rokit](https://github.com/rojo-rbx/rokit) to pin reviewed tools
and [Selene](https://kampfkarren.github.io/selene/) to configure lint for the game's API usage.
These links are reference entrypoints; they were not refreshed during offline kit assembly.

Game gate example, after the tools already exist on PATH:

```sh
set -eu
selene src
mkdir -p build
rojo build -o build/example.rbxlx
for suite in tools/test_*.lua tools/sim_*.lua; do
    [ -f "$suite" ] || continue
    luajit "$suite"
done
```

Keep a reservation sheet with session, path, writer and completion state. A Studio edit
requires returning the change to its declared source before the next pipeline build.
