<div align="center">

# 🧱 roblox-agent-skills

**Twelve Agent Skills that teach AI coding agents to build Roblox games without losing saves, double-charging players or trusting the client.**

![skills](https://img.shields.io/badge/skills-12-e11d48) ![Luau](https://img.shields.io/badge/Luau-tested%20with%20LuaJIT-2563eb?logo=lua&logoColor=white) [![MIT](https://img.shields.io/badge/license-MIT-lightgrey)](LICENSE)

[Skills](#skills-and-evidence) · [Install](#manual-installation) · [Principles](#design-principles) · [Contribute](#validation-and-contribution)

</div>

## Start with the problem you have

| Problem | Skill |
|---|---|
| Players lose progress, or two servers overwrite a save | [datastore-sessions](skills/roblox-datastore-sessions/SKILL.md) |
| A purchase is granted twice, or never | [monetization](skills/roblox-monetization/SKILL.md) |
| Exploiters spam your remotes | [remotes-security](skills/roblox-remotes-security/SKILL.md) |
| You can only test by opening Studio | [headless-tests](skills/roblox-headless-tests/SKILL.md) |
| You don't know if the economy is too slow or too fast | [economy-sim](skills/roblox-economy-sim/SKILL.md) |
| The agent needs to drive Studio | [studio-mcp](skills/roblox-studio-mcp/SKILL.md) |

Try one:

```sh
git clone https://github.com/reliasdomi/roblox-agent-skills && cd roblox-agent-skills
mkdir -p ~/.claude/skills
cp -R skills/roblox-datastore-sessions ~/.claude/skills/
```

## What is proven and what is not

Every skill says what was actually checked, and the table below repeats it. The techniques
come from a pipeline that builds and checks games without a human playtester. No game from
it is claimed to be published, to have players or to earn money. Platform and research
claims are dated to October 2026. The skills never install software, update themselves or
authorize external actions.

## Skills and evidence

`Verified` means the named observation/check ran. `Automated only` means behavior was
checked using doubles or a model. `Unverified` means that environment or claim has
not been established. One item's label never extends to the whole skill or a game.

| Skill | What it does | Verification status |
|---|---|---|
| [roblox-project-setup](skills/roblox-project-setup/SKILL.md) | Source ownership, Rojo/rokit/Selene layout and one gate | **Verified**: source gate; **Unverified**: new project mapping/runtime |
| [roblox-headless-tests](skills/roblox-headless-tests/SKILL.md) | LuaJIT logic tests, injected services, virtual time and failure cases | **Verified**: local harness; **Automated only**: service doubles |
| [roblox-datastore-sessions](skills/roblox-datastore-sessions/SKILL.md) | Lease-locked profiles, fixed operations, final saves and shutdown | **Verified**: bundled suites; **Automated only**: DataStore behavior |
| [roblox-remotes-security](skills/roblox-remotes-security/SKILL.md) | Authoritative validation, token bucket and abuse matrix | **Verified**: limiter test; **Unverified**: multi-client gameplay |
| [roblox-monetization](skills/roblox-monetization/SKILL.md) | Durable receipts, pass cache, policy boundaries and dated shop patterns | **Automated only**: receipts/passes; **Verified**: historical API observations |
| [roblox-economy-sim](skills/roblox-economy-sim/SKILL.md) | Pure economy and a virtual-player pacing gate | **Verified**: suites/simulation; **Unverified**: fun/retention |
| [roblox-studio-mcp](skills/roblox-studio-mcp/SKILL.md) | Local stdio client, explicit Studio targets and measured scenarios | **Automated only**: generalized client; **Unverified**: fresh registration |
| [roblox-mobile-touch-qa](skills/roblox-mobile-touch-qa/SKILL.md) | Emulator taps/drags/captures/recordings with adb | **Verified**: source Android launcher actions; **Unverified**: in-app input/multi-touch |
| [roblox-open-cloud-publish](skills/roblox-open-cloud-publish/SKILL.md) | Staging-default upload with protected keys, confirmation and gate | **Verified**: source refusals; **Automated only**: bundled guards; **Unverified**: upload |
| [roblox-discovery-first-session](skills/roblox-discovery-first-session/SKILL.md) | Dated discovery guidance and first 60/180-second onboarding | **Verified**: source research; **Unverified**: live traffic/funnel delivery |
| [roblox-market-research](skills/roblox-market-research/SKILL.md) | Public endpoint research and earnings-rank versus player comparisons | **Verified**: source API reads; **Unverified**: current data/revenue amounts |
| [roblox-multi-agent-build](skills/roblox-multi-agent-build/SKILL.md) | Planner-owned contracts, path reservations, briefs and review | **Verified**: source brief method; **Unverified**: new-session integration |

## Manual installation

Clone or obtain the kit through your normal reviewed workflow. Copy a selected skill
folder into the agent's skills directory, preserving `SKILL.md`, `references/` and
`scripts/`. For example, from the kit root:

```sh
mkdir -p ~/.claude/skills
cp -R skills/roblox-headless-tests ~/.claude/skills/
```

Or symlink a selected skill from the reviewed checkout:

```sh
mkdir -p .agents/skills
ln -s "$PWD/skills/roblox-headless-tests" .agents/skills/roblox-headless-tests
```

Use `~/.claude/skills` for a personal Claude Code installation, `.claude/skills` for
project scope, or `.agents/skills` for agents that support that project directory.
Check the particular agent's supported discovery locations. Install only chosen
folders; no installer or agent-configuration injection is provided.

Runtime helpers are optional. Android QA needs existing adb/emulator tools; Studio
needs its built-in MCP executable; a game setup needs existing Rojo/rokit/Selene.
The **kit validation gate** needs only LuaJIT, Python 3 standard library and POSIX shell.
No third-party language packages are used.

Tests run from the full kit root. The receipt integration test deliberately loads the
adjacent session skill; the monetization runtime template has injected dependencies
and does not import that sibling. When transplanting tests into a game, adjust harness
paths to the actual copied modules and keep tests loading those modules.

## Design principles

- One source of truth and one writer per script/profile. The server owns rewards,
  money, inventory, eligibility and purchase effects.
- Small entrypoints with actionable rules; detailed templates and scenarios live
  in references/scripts. No framework or dependency installation is required.
- Inject services and time into testable Lua 5.1 modules. Preserve fixed operations
  through ambiguity; never report timeout as a successful save.
- Local tests, engine checks, emulator input and publication are separate evidence.
  Successful transport or a screenshot alone does not prove a button activated.
- Safe defaults: no paid randomness by default, no network MCP exposure, staging
  publication only by explicit authorization, no stored keys or price changes.
- Official dated sources for platform claims; no numeric platform limits, invented
  revenues, private source names, game identifiers or machine paths.

## Validation and contribution

```sh
tools/check.sh
```

The gate validates all skill frontmatter/public-content hygiene, runs every bundled
Lua test and simulation, compiles bundled Python, checks shell syntax and runs local
Python helper/guard tests. It never starts Studio, an emulator or an upload.
`validate.py` intentionally accepts a small valid YAML subset: a plain `name` and a
JSON-quoted one-line `description`, with no extra frontmatter keys.

Contributions should explain the source, invariant, changed behavior and evidence.
Keep each `SKILL.md` below roughly 200 lines. Add tests that load the shipped code;
a regression test must fail on the base implementation and pass on the change.
For genuinely new modules, state the absent-base exception and exercise a relevant
broken variant. Record unexecuted checks; preserve existing style and ownership.
Run the gate and scan the public diff for secrets/private details. Maintainer review
is required before integration/publication. See [AGENTS.md](AGENTS.md) for repo rules
and [ATTRIBUTION.md](ATTRIBUTION.md)/[NOTICE](NOTICE) for adapted source notices.

[MIT license](LICENSE), copyright 2026 reliasdomi. Retained third-party notices have
their stated terms; see `third-party-licenses/Apache-2.0.txt`.
