# Persistence fault matrix

A store double must clone inputs/outputs so the test cannot mutate stored data accidentally.
An `UpdateAsync` double must re-evaluate the transform with the same prior value and,
separately, with a competing committed value. Side effects inside a transform are forbidden.

| Injection | Assert |
|---|---|
| read failure | no playable defaults, no write |
| failure before commit | stored value unchanged; fixed operation can retry |
| failure after commit | stored value changed once; retry confirms without a second grant |
| callback repeated | identical output for identical inputs, no external side effects |
| competing owner | stale generation/revision rejected |
| cancelled transform | nil result is failure, never a successful save |
| suspended write | deadline reports failure; in-flight barrier survives |
| malformed envelope/profile | fail closed; preserve original record |
| profile mutated after prepare | stored snapshot remains unchanged |
| departure during load | acquired session final-saved/released without admission |

See `../roblox-datastore-sessions/scripts/test_sessions.lua` from the **skills directory**
for the bundled fake store and its real Data adapter scenarios. It is an adjacent skill,
not a runtime dependency of the scheduler. Evidence records include build/source hash,
command, clock schedule, expected result, observed result and unexecuted cases.
