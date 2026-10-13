# Dated signals and a measurable storyboard

Platform evidence below is **as of 2026-10**. Source research was consulted on
2026-10-12; this kit was assembled offline on 2026-10-13.

| Documented subject | Official source | Design hypothesis to test |
|---|---|---|
| qualified play, engagement/retention, social and spending signals | [Discovery](https://create.roblox.com/docs/discovery), [FAQ](https://create.roblox.com/docs/discovery-faq) | align visible promise with immediate action |
| longer-term retention and monetization emphasis | [August announcement](https://devforum.roblox.com/t/boost-your-discovery-by-building-games-people-want-to-play/4779042) | choose repeatable goals and sustainable content |
| first-session funnel logging | [Funnel events](https://create.roblox.com/docs/production/analytics/funnel-events) | instrument each server-confirmed transition |
| thumbnail personalization and accurate variants | [Thumbnails](https://create.roblox.com/docs/production/promotion/thumbnails), [Open Cloud announcement](https://devforum.roblox.com/t/new-opencloud-apis-for-analytics-events-experiments-and-thumbnail-personalization/4828676) | compare truthful alternative compositions |
| retention and monetization reporting | [Retention](https://create.roblox.com/docs/production/analytics/retention), [monetization](https://create.roblox.com/docs/production/analytics/monetization) | compare cohorts of the same acquisition source/build |

Do not invent universal "good" metric thresholds, guaranteed discovery schedules or
causal revenue forecasts. Check the current dashboard definition and cohort grain
before comparing builds. A single snapshot cannot show a trend.

## Example funnel adapter

This is server wiring adapted from the source pipeline, not a delivery guarantee.
API claim **as of 2026-10**: [LogOnboardingFunnelStepEvent usage](https://create.roblox.com/docs/production/analytics/funnel-events).

```lua
local analytics = game:GetService("AnalyticsService")
local attempted = {}
local function funnel(player, step, name)
    local seen = attempted[player]
    if not seen then seen = {}; attempted[player] = seen end
    if seen[step] then return end
    seen[step] = true
    local ok = pcall(analytics.LogOnboardingFunnelStepEvent, analytics, player, step, name)
    if not ok then
        -- Record a bounded diagnostic; do not block gameplay.
    end
end
-- Call only after the authoritative transition; clear attempted[player] on leave.
```

The marker means **attempted once in this server session**, not delivered exactly once.
Keep gameplay tutorial progression separate from telemetry success. On rejoin, decide
explicitly whether the funnel is per session or per player's first onboarding. Persist
that gameplay state through the normal profile owner; do not write inside telemetry.

## Storyboard review sheet

| Window | Observable result | Evidence available before publication |
|---|---|---|
| first 60 seconds | action changes a visible state without explanatory overload | timed scenario / storyboard |
| 61–180 seconds | earned reward/upgrade, next goal and tutorial exit | model + Studio state checks |
| after first loop | optional offer with understandable benefit | mockup + lookup-failure state |
| return | useful next goal, honest offline reward | pure model + saved-profile scenario |

Each proposed target needs a player/device scenario, timestamps, server state and
an unexecuted-case list. Concept art can judge readability beside other thumbnails,
but is not a live impression test. Do not use polished mockups to claim feature delivery.
