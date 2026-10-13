---
name: roblox-discovery-first-session
description: "Design a measurable first 60/180 seconds and onboarding funnel using dated Roblox discovery evidence; use during concept validation, onboarding design and promotion preparation."
---
# Discovery and the first session

## When to use
Use before implementing onboarding or promising that promotional art will bring players. Read [signals-and-funnel.md](references/signals-and-funnel.md) for official links, dates and telemetry wiring.

## Rules
- Separate documented recommendation signals from proposed design targets. A target is not a guaranteed algorithmic boost.
- As of 2026-10, Roblox documentation describes recommendation signals including qualified play, engagement, retention, social play and monetization. [Discovery](https://create.roblox.com/docs/discovery), [discovery FAQ](https://create.roblox.com/docs/discovery-faq).
- As of 2026-10, the August announcement emphasizes long-term retention and monetization together. It is dated platform guidance, not a prediction for a new concept. [Announcement](https://devforum.roblox.com/t/boost-your-discovery-by-building-games-people-want-to-play/4779042).
- As of 2026-10, thumbnail personalization is a documented promotion tool; variants must accurately represent the experience. [Thumbnails](https://create.roblox.com/docs/production/promotion/thumbnails).
- Concept renders can establish legibility, composition and a timed storyboard. They cannot establish clicks, demand, retention, fun or payer conversion.
- No game built with the source pipeline is claimed to be published, played by users or earning money.

## Procedure
1. Write the promise in one sentence and the first meaningful action in one verb. Choose an immediate observable result.
2. Storyboard 0–60 seconds: spawn, orient, act, feedback. Storyboard 61–180: first earned upgrade/reward, a next goal and tutorial exit. These windows are design choices.
3. Map funnel steps to server-observed completion: joined, first action, first reward, first upgrade, tutorial done. Keep step names/order stable across the compared build.
4. As of 2026-10, onboarding funnel events are documented through `AnalyticsService:LogOnboardingFunnelStepEvent`. Use the reference wiring and inspect delivery in an authorized published test environment. [Funnel events](https://create.roblox.com/docs/production/analytics/funnel-events).
5. Prepare truthful thumbnail variants and a mobile shop mockup. Keep shop introduction after a completed gameplay loop as a design hypothesis, then measure it.
6. Record elapsed milestones in automation, identify unexecuted live metrics and compare real cohorts only after data exists.

## How to verify
A simulation can time scripted progression. A Studio scenario can observe action/reward flow. Neither supplies recommendation, retention or spending data. As of 2026-10, inspect actual retention and monetization reports when available. [Retention](https://create.roblox.com/docs/production/analytics/retention), [monetization analytics](https://create.roblox.com/docs/production/analytics/monetization).

## Verification status
- **Verified**: source research recorded the linked official guidance in October 2026; no refresh was performed during offline assembly.
- **Automated only**: first-session timing can be checked with the bundled economy model or game-specific scenarios.
- **Unverified**: funnel delivery in a published game, real retention, recommendation traffic and thumbnail conversion.
