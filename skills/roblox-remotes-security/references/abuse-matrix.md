# Boundary cases

| Case | Required assertion |
|---|---|
| valid action | one authoritative mutation; correct recipients |
| wrong count/type/shape, NaN, infinity | no mutation, exception or expensive service call |
| unknown identifier | allowlist rejects |
| unrelated or wrong-owner Instance | target unchanged |
| burst and sustained spam | rejected by per-player budget; other player progresses |
| stale character, respawn, dead player | stale request rejected; new character works |
| expired/paused profile | no reward or purchase mutation |
| player leaves during yield | no stale mutation or retained state |
| two players act simultaneously | isolated budgets and profiles |
| private response | visible only to intended client |
| public effect | each relevant client sees it once |
| geometry/state changes during wait | revalidation rejects stale conditions |

Use [Roblox's client-server boundary reference](https://create.roblox.com/docs/scripting/security/client-server-boundary)
and [testing modes](https://create.roblox.com/docs/studio/testing-modes) when preparing live checks.
These are documentation entrypoints; no numeric platform limits are assumed.

Pure finite check:

```lua
local function finite(n)
    return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end
```

Do not weaken the production validator to drive the tests. Tag temporary probes with
a unique prefix, capture server/client output, and remove them after the repro loop.
