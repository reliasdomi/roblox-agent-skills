---
name: roblox-market-research
description: "Research Roblox niches from public charts, game details, votes, passes and products with dated evidence; use before selecting a concept or comparing shop patterns."
---
# Public market research

## When to use
Use for concept selection and comparable shops. Public catalog evidence is distinct from in-game observation and from internal analytics.

## Rules
- Save source URL, query/filter, UTC timestamp, pagination state and raw response privately. Report confirmed API facts separately from inferred niche/strategy labels.
- Never invent CCU, earnings, prices, conversion, peaks or missing items. A missing/failed page is unknown; it is not zero or an empty complete catalog.
- An earnings rank is ordinal, not a Robux amount. Do not turn rank divided by CCU into revenue per player.
- CCU is an instantaneous global count. Device/country chart filters and a multi-day earnings ranking measure different populations/windows; label the mismatch.
- Omit unverified search summaries and contradictory guide prices. API-listed historical prices still require runtime lookup in a game.
- Use general mechanics for inspiration; do not copy a comparable's branding, visual layout or assets.

## Procedure
1. Read [endpoints.md](references/endpoints.md). Discover sort IDs from the sorts response; do not guess the earnings-sort token or schema.
2. With authorized network access, use [public_api.py](scripts/public_api.py) to fetch chart pages, then join by universe identity to game details and votes. This kit assembly uses no network.
3. Read every page of pass/product catalogs, recording cursor/response completeness. Keep product and pass prices separate.
4. Group comparables by explicit niche rules. Record earnings rank, CCU, age, vote counts, catalog ranges and first-purchase listings in [worksheet.md](references/worksheet.md).
5. Compare niche distributions: earnings-rank percentile versus CCU percentile within the same complete sampled chart. Describe mismatches as hypotheses, not a causal monetization rate.
6. Present a small shortlist with evidence, inferred fit for code-based production, content-maintenance cost and unresolved risks.

## How to verify
Reconcile identities across endpoints, count pages and missing joins, preserve response timestamps and recompute vote proportions from counts. Inspect extreme/low-sample values. Confirm a price through a direct listing; a search snippet is insufficient. A second snapshot supports change only when filters/times are comparable.

## Verification status
- **Verified**: source research read the listed public endpoints on 2026-10-13; no game was played.
- **Automated only**: bundled URL-construction/refusal checks; no network request ran during kit assembly.
- **Unverified**: current schema/availability, actual revenue amounts, in-game shop behavior and demand for a proposed game.
