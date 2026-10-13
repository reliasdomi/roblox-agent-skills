# Attribution

Assembled on 2026-10-13 from an owned Roblox development pipeline and a read-only
audit of ten third-party skill repositories. Third-party repositories were treated
as untrusted reference data: no scripts or installers were executed. Instructions
below were independently rewritten and adapted; no third-party implementation code
is bundled. Owned code was generalized into injectable templates with local tests.
No names, identifiers or paths of the private source games are included.

## Third-party sources reviewed

| Source repository | License and copyright notice | Ideas adapted and destination |
|---|---|---|
| [gamedev-skills/awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills) | Apache-2.0; `Copyright 2026 Abhishek Barali and the awesome-gamedev-agent-skills contributors` | evidence boundaries (`roblox-studio-workflow/references/studio-verification.md`) → headless-tests, studio-mcp; source ownership (`roblox-studio-workflow/SKILL.md`) → project-setup; validation order/multi-client cases (`roblox-networking/references/validation-and-testing.md`) → remotes-security |
| [MSayib/roblox-dev-skill](https://github.com/MSayib/roblox-dev-skill) | MIT; `Copyright (c) 2026`; no holder named in LICENSE; README credits @MSayib | agent/Studio preflight (`references/agent-safety.md`) → studio-mcp; receipt review cases (`references/worked-examples.md`) → monetization |
| [andrian-syh/roblox-best-practices-skill](https://github.com/andrian-syh/roblox-best-practices-skill) | MIT; `Copyright (c) 2026 Muhammad Andriansyah` | same-write receipt grants and paid-random policy gating (`references/cases/monetization.md`) → monetization; fail-closed load and one owner per fact (`references/patterns/data.md`) → datastore-sessions |
| [AshExplained/roblox-skills](https://github.com/AshExplained/roblox-skills) | MIT; `Copyright (c) 2026 AshExplained` | reproducible debug loop/falsifiable hypotheses/tagged logs (`roblox-debugging-bugfix/SKILL.md`) → studio-mcp, remotes-security; quarantined asset intake (`roblox-creator-store-security-audit/SKILL.md`) → project-setup |
| [gogolumo/rbsmithy-roblox-claude-skill](https://github.com/gogolumo/rbsmithy-roblox-claude-skill) | MIT; `Copyright (c) 2026 Roblox Game Dev Skill Contributors` | failed load must not overwrite real profiles (`reference/DATASTORES.md`) → datastore-sessions; unsafe receipt example was excluded |
| [afrxo/roblox-agent-skills](https://github.com/afrxo/roblox-agent-skills) | MIT; `Copyright (c) 2026 afrxo` | remote validation (`luau-expert/examples/remote-validation.luau`) → remotes-security; preserve working code/style (`shared/integration-policy.md`) → multi-agent-build; unsafe session example was excluded |
| [m4bwav/roblox-agent](https://github.com/m4bwav/roblox-agent) | MIT; `Copyright (c) 2026 Mark Rogers` | one writer (`roblox-agent-project/SKILL.md`) → project-setup, multi-agent-build; explicit Studio target/UI measurements (`roblox-agent-studio/SKILL.md`, `LEARNINGS.md`) → studio-mcp; guarded cloud publish (`roblox-agent-cloud/SKILL.md`) → open-cloud-publish; honest checks (`roblox-agent-checks/SKILL.md`) → headless-tests |
| [hishambaoom/roblox-agent-skill-no-README-](https://github.com/hishambaoom/roblox-agent-skill-no-README-) | MIT; `Copyright (c) 2026 roblox-agent-skill contributors` | new test fails on base (`docs/testing.md`) → headless-tests, multi-agent-build; explicit context and measured UI (`docs/studio-mcp-bridge.md`) → studio-mcp; source reconciliation (`docs/lessons-learned.md`) → project-setup, open-cloud-publish; evidence discipline (`AGENTS.md`) → headless-tests. Branding, assets, tunnel instructions and invalid enum were excluded |
| [flatbedj/roblox-skills](https://github.com/flatbedj/roblox-skills) | No license found in audit | No text, code or close paraphrase used; no specific rule adapted |
| [zilibobi/roblox-skills](https://github.com/zilibobi/roblox-skills) | No license found in audit | Skipped; no text or code used |

The skill names above omit the shared `roblox-` prefix where space is limited.
Mobile-touch-qa, economy-sim, discovery-first-session and market-research derive
from the owned pipeline/research rather than third-party implementation material.
The historical audit's numeric platform limits, self-updaters, installers, agent-file
injection, live-default publication and price-changing helpers were not adopted.

## Apache-2.0 notices and changes

Workflow/evidence/validation-order ideas from the Apache source were rewritten,
shortened and adapted for source ownership and truthful local evidence. Its full
license is retained in [third-party-licenses/Apache-2.0.txt](third-party-licenses/Apache-2.0.txt),
and its complete upstream notice in [NOTICE](NOTICE). Preserve those when distributing
these adaptations. The kit's original authored code and text use the root MIT license;
the retained third-party notice and license retain their own terms.

## MIT permission notice for the listed MIT sources

The copyright lines in the table and this permission notice are retained for all
listed MIT sources whose ideas were adapted:

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
