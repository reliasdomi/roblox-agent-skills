# Endpoint families observed on 2026-10-13

These official Roblox public endpoints are the dated source for catalog/player facts.
They are not a promise of a stable schema; inspect each response before extracting data.
Platform/money observations are **as of 2026-10**.

| Purpose | Official endpoint |
|---|---|
| available chart sorts | `https://apis.roblox.com/explore-api/v1/get-sorts` |
| selected chart content | `https://apis.roblox.com/explore-api/v1/get-sort-content` |
| game details and current players | `https://games.roblox.com/v1/games?universeIds=<comma-separated-identifiers>` |
| vote counts | `https://games.roblox.com/v1/games/votes?universeIds=<comma-separated-identifiers>` |
| pass catalog | `https://apis.roblox.com/game-passes/v1/universes/<universe-id>/game-passes` |
| product catalog | `https://apis.roblox.com/developer-products/v2/universes/<universe-id>/developerproducts` |
| comparable search | `https://apis.roblox.com/search-api/omni-search` |

As of 2026-10, the source observed an earnings chart described as Robux spent over
seven days, with rank but no monetary amounts, through
[sort discovery](https://apis.roblox.com/explore-api/v1/get-sorts) and
[chart content](https://apis.roblox.com/explore-api/v1/get-sort-content).
Preserve the actual sort label/window when refreshing; never infer it from a token name.

Use the captured sort ID, device/country filters and pagination parameters from an
inspected request/response. Do not assume a `data` field, a specific cursor name or an
array position across APIs. Log the extraction paths next to the snapshot. Join games,
passes and products by universe identity; place IDs are a different identity.

The reader fetches **one page**. A complete research run must explicitly follow the
response's pagination contract until exhausted. A rate-limit or malformed response
stops the run; preserve partial status and resume deliberately. Do not hammer retries.

Example invocation for a request whose sort parameters you have already inspected:

```sh
python3 skills/roblox-market-research/scripts/public_api.py sorts > artifacts/sorts.json
python3 skills/roblox-market-research/scripts/public_api.py chart --query "$REVIEWED_CHART_QUERY" > artifacts/chart-page.json
```

Keep runtime IDs and raw response files in the research workspace, not the public kit.
