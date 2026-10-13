# Policy boundary and dated shop observations

All platform claims below are **as of 2026-10**, transcribed from dated source research.
Links were not refreshed during this offline kit assembly. Recheck them before launching.

- Passes represent one-time privileges; developer products support repeat purchases.
  [Passes](https://create.roblox.com/docs/production/monetization/passes),
  [developer products](https://create.roblox.com/docs/production/monetization/developer-products).
- Read display prices at runtime through `GetProductInfoAsync`; do not assume the
  displayed price matches a stored reference price.
  [Passes](https://create.roblox.com/docs/production/monetization/passes).
- Paid random items require visible odds and player restrictions, including purchases
  through currency bought with Robux. Query
  `PolicyService:GetPolicyInfoForPlayerAsync`; fail closed on an unavailable result and
  respect `ArePaidRandomItemsRestricted` before an offer can be purchased.
  [Paid random items](https://create.roblox.com/docs/production/monetization/paid-random-items),
  [May 2026 clarification](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622).
- Refund-aware benefits need a defined reversal policy. A receipt-only test does not
  establish refund support.
  [Transaction refunded webhook](https://devforum.roblox.com/t/new-transaction-refunded-webhook-notifies-when-a-purchase-is-cancelled/4890339).

## API observations: 2026-10-13, approximately 13:10 UTC

**Verified**: source researchers read these listings from public Roblox APIs. No
in-game shop was opened. Prices are historical observations, never runtime constants
or recommendations to change live prices.

Endpoint families (replace the placeholder privately, not in the public kit):

- `https://apis.roblox.com/game-passes/v1/universes/<universe-id>/game-passes`
- `https://apis.roblox.com/developer-products/v2/universes/<universe-id>/developerproducts`

| Observed comparable | Confirmed API listing | Interpretation |
|---|---|---|
| +1 Stone Skipping | auto pass 25 Robux; products starting at 5 | low entry offer and ordered multipliers |
| Build a Phone Empire | auto hiring 25; design slot 99; double money 149 | convenience before higher-value permanent perks |
| Merge a Mini Army | double speed 99; double spawn 199; auto merge 249 | layered automation |
| 7 Days Cat-Sitting | revive product 19 | contextual consumable |

The research observed first purchase offers below 10 Robux in five of seven sampled
incremental/random-collection games: stage skips at 2 or 3, first multipliers at 4 or 5,
and offline multipliers at 4 to 9. This is a sample observation, not a platform rule
or evidence those prices cause conversion. The exact individual response snapshots
were not provided to this kit; the dated research is the provenance boundary.

**Unverified**: causal effect on revenue, regional/personalized prices, in-game ordering
and current availability. Larger consumable catalogs, gift variants and multiplier
ladders suggest shop patterns; the interpretation is inferred. A gift product needs
its own durable recipient/grant contract and is not implemented by this adapter.
