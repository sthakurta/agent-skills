# agent-skills

Vendored snapshots of open agent skills (`SKILL.md` directories) from engineers and organizations who publish them for Claude Code, Cursor, and Codex. Each collection keeps its own layout, license, and attribution under [`skills/`](skills/).

The files are plain copies, so the repository is browsable and usable without git submodules. [`skills/SOURCES.md`](skills/SOURCES.md) records the upstream URL, commit SHA, import date, and license for every collection. Refresh the snapshots with [`scripts/update-skills.sh`](scripts/update-skills.sh).

## Layout

```
skills/
  SOURCES.md
  mattpocock/          MIT
  addyosmani/          MIT
  superpowers/         MIT          (skills portion of obra/superpowers)
  anthropics/          Apache-2.0 per skill
  tech-leads-club/     MIT + CC-BY-4.0
  vercel-labs/         MIT (README grant)
  openai/              Apache-2.0 or MIT per skill
  trading/             finance, news, sentiment, and market skills
```

Each folder contains `UPSTREAM.md`, the upstream `LICENSE` or `README` that states the grant, and that source's `skills/` tree. Category folders and per-skill `LICENSE.txt` files are left where upstream put them.

## How to use a skill

A skill is a directory whose `SKILL.md` has YAML frontmatter (`name`, `description`) and instructions. Copy that directory into the skills path your agent reads, keeping `SKILL.md` at the top of the copied directory:

| Agent | Project path | User path |
|---|---|---|
| Cursor | `.cursor/skills/<name>/` | `~/.cursor/skills/<name>/` |
| Claude Code | `.claude/skills/<name>/` | `~/.claude/skills/<name>/` |
| Codex | `.agents/skills/<name>/` | `~/.agents/skills/<name>/` |

Example:

```bash
mkdir -p .cursor/skills
cp -a skills/superpowers/skills/test-driven-development .cursor/skills/
```

Restart the agent session, or start a new one, so it picks up the new skill. Upstream install docs in each collection's `README.md` describe plugin marketplaces and other installers when those exist.

## Collections

Counts are `SKILL.md` files in this snapshot (2026-11-30). SHAs and license notes live in [`skills/SOURCES.md`](skills/SOURCES.md).

| Folder | Upstream | Commit | License | Skills |
|---|---|---|---|---|
| [`mattpocock`](skills/mattpocock) | [mattpocock/skills](https://github.com/mattpocock/skills) | [`255351f`](https://github.com/mattpocock/skills/commit/255351f0a1d3a3a1b6fcf87200c1110f5e8c5777) | MIT | 39 |
| [`addyosmani`](skills/addyosmani) | [addyosmani/agent-skills](https://github.com/addyosmani/agent-skills) | [`e997ac5`](https://github.com/addyosmani/agent-skills/commit/e997ac5b9a74eab332d5e9793bb38a38c8cfdd74) | MIT | 26 |
| [`superpowers`](skills/superpowers) | [obra/superpowers](https://github.com/obra/superpowers) | [`22f0b46`](https://github.com/obra/superpowers/commit/22f0b463e7a5e579904dd6211a520321035526f7) | MIT | 15 |
| [`anthropics`](skills/anthropics) | [anthropics/skills](https://github.com/anthropics/skills) | [`e4bb5d9`](https://github.com/anthropics/skills/commit/e4bb5d960d87126ff3b3a8af1a104b7db67560ba) | Apache-2.0 per skill | 18 |
| [`tech-leads-club`](skills/tech-leads-club) | [tech-leads-club/agent-skills](https://github.com/tech-leads-club/agent-skills) | [`d0c46bf`](https://github.com/tech-leads-club/agent-skills/commit/d0c46bfad8b1a428035beb91c1ee70a6d7356536) | MIT + CC-BY-4.0 | 95 |
| [`vercel-labs`](skills/vercel-labs) | [vercel-labs/agent-skills](https://github.com/vercel-labs/agent-skills) | [`5a37a63`](https://github.com/vercel-labs/agent-skills/commit/5a37a6329fbad3666c3207392a6a7c0110e92efb) | MIT | 9 |
| [`openai`](skills/openai) | [openai/skills](https://github.com/openai/skills) | [`49f948f`](https://github.com/openai/skills/commit/49f948faa9258a0c61caceaf225e179651397431) | Apache-2.0 or MIT per skill | 36 |

**238 skills** in total.

### Why these extra collections

The five named sources are all present. Two further official catalogs are included:

- **Vercel Labs** ([vercel-labs/agent-skills](https://github.com/vercel-labs/agent-skills)) is Vercel's own agent-skills repository (React, Next.js, and Vercel deploy skills). The README license section says MIT. Upstream ships no separate `LICENSE` file, so the README is vendored with the skills.
- **OpenAI** ([openai/skills](https://github.com/openai/skills)) is the Codex skills catalog. Each skill carries its own `LICENSE.txt`. Skills under Apache-2.0 or MIT are included with that file.

A third optional collection was left out. Other widely starred repositories in this space are agent harnesses or persona packs, and this tree is limited to skill collections with a clear permissive grant.

## Trading

[`skills/trading/`](skills/trading) holds finance skills: market analysis, news, sentiment, screeners, and trade planning. **148 skills.** Each source has its own `LICENSE`, `README.md`, and `UPSTREAM.md`. Provenance is in [`skills/SOURCES.md`](skills/SOURCES.md).

| Folder | Upstream | Commit | License | Skills |
|---|---|---|---|---|
| [`tradermonty`](skills/trading/tradermonty) | [tradermonty/claude-trading-skills](https://github.com/tradermonty/claude-trading-skills) | [`4575d44`](https://github.com/tradermonty/claude-trading-skills/commit/4575d44819bd9420b2f9462c23e268c233d031c4) | MIT | 74 |
| [`himself65`](skills/trading/himself65) | [himself65/finance-skills](https://github.com/himself65/finance-skills) | [`a085078`](https://github.com/himself65/finance-skills/commit/a0850786e72aa23b92862f9f1635b0de506fe206) | MIT | 26 |
| [`awesome-finance-skills`](skills/trading/awesome-finance-skills) | [RKiding/Awesome-finance-skills](https://github.com/RKiding/Awesome-finance-skills) | [`853f09b`](https://github.com/RKiding/Awesome-finance-skills/commit/853f09b4d0baae747759ed31e21ed5c5b2316a5f) | Apache-2.0 | 10 |
| [`trader-skill`](skills/trading/trader-skill) | [Jakeschincariol/trader-skill](https://github.com/Jakeschincariol/trader-skill) | [`5189e79`](https://github.com/Jakeschincariol/trader-skill/commit/5189e79b9a480755a3733ac9713f5353981dbe18) | MIT | 11 |
| [`day-trader-skill`](skills/trading/day-trader-skill) | [Jakeschincariol/day-trader-skill](https://github.com/Jakeschincariol/day-trader-skill) | [`3d0f4ef`](https://github.com/Jakeschincariol/day-trader-skill/commit/3d0f4ef6986f4984b7c6bd46f7ff4f87744c3abd) | MIT | 11 |
| [`ai-trading-claude`](skills/trading/ai-trading-claude) | [zubair-trabzada/ai-trading-claude](https://github.com/zubair-trabzada/ai-trading-claude) | [`c6d7252`](https://github.com/zubair-trabzada/ai-trading-claude/commit/c6d7252211a72405cefaff3e62d27a032c58348c) | MIT | 16 |

All six requested repositories exist and publish a permissive license, so each one is vendored. TraderMonty's copy is the `skills/` tree (screeners, calendars, chart studies), not the packaged duplicates or the example workspace. himself65 keeps the `plugins/<group>/skills/` layout (market data, sentiment, news readers). Awesome-finance-skills is the Apache-2.0 AlphaEar set: news, sentiment, stock data, and a forecasting skill, including the checkpoint that skill loads. Jake Schincariol's two packs are separate: an investing set and a day-trading set. They share seven directory names, and the `SKILL.md` text differs, so both copies are kept. Zubair Trabzada's tree includes the analysis skills, the `trade` router, the specialist agent prompts, and the PDF helper those skills call.

Nothing already in the other collections was byte-identical to a trading skill, so nothing was dropped as a duplicate. The Anthropic and OpenAI catalogs in this snapshot have no trading skills. No further finance collection was added: the search did not turn up another skill set that was both clearly about markets and a better fit than these six.

## Licenses and attribution

Redistribution follows the upstream grant. The update script copies a skill when its license is Apache-2.0, MIT, or CC-BY-4.0, and leaves anything else as a link.

- **Matt Pocock, Addy Osmani, and obra/superpowers** are MIT. The root `LICENSE` is in each folder.
- **Anthropic** has no repository-level license. Every included skill has its own Apache-2.0 `LICENSE.txt`, including `docx`, `pdf`, `pptx`, `xlsx`, and `frontend-design` at commit `e4bb5d9`. `THIRD_PARTY_NOTICES.md` is vendored with them. Office schemas used by the document skills are included. Canvas fonts in `canvas-design` are included with the SIL Open Font License files upstream shipped beside them.
- **Tech Leads Club** ([tech-leads-club/agent-skills](https://github.com/tech-leads-club/agent-skills)) is the public Tech Leads Club catalog. The root `LICENSE` is dual: MIT for software, and [CC-BY-4.0](https://creativecommons.org/licenses/by/4.0/) for Tech Leads Club `SKILL.md` text. Attribute Tech Leads Club and link to the upstream repository. The skill files in this snapshot are unmodified. Twelve skills ship a separate Apache-2.0 or MIT `LICENSE.txt` (cloud deploy, Sentry, security, Figma, and GitHub workflows); those files stay next to the skill. The monorepo CLI, marketplace, and lockfile are not part of this copy. The catalog's `(category)/skill-name` layout is preserved.
- **Vercel Labs** is MIT as declared in the vendored README.
- **OpenAI** skills are included only with their own Apache-2.0 or MIT `LICENSE.txt`. Notion's skills in this snapshot are MIT.
- **Trading collections** are MIT, except [RKiding/Awesome-finance-skills](https://github.com/RKiding/Awesome-finance-skills), which is Apache-2.0. Each folder keeps the upstream `LICENSE`.

## Link-only paths

These upstream paths have no permissive license file, so they are not in the tree:

| Source | Path | Reason |
|---|---|---|
| anthropics/skills | `skills/doc-coauthoring` | No `LICENSE.txt`, and the repo has no root license |
| anthropics/skills | `spec/` | No license file |
| anthropics/skills | `template/` | No license file |
| openai/skills | `.curated/figma`, `figma-use`, `figma-implement-design`, `figma-generate-design`, `figma-generate-library`, `figma-create-new-file`, `figma-create-design-system-rules`, `figma-code-connect-components` | Figma Developer Terms, not a permissive grant |

Upstream links, at the imported commits:

- https://github.com/anthropics/skills/tree/e4bb5d960d87126ff3b3a8af1a104b7db67560ba/skills/doc-coauthoring
- https://github.com/anthropics/skills/tree/e4bb5d960d87126ff3b3a8af1a104b7db67560ba/spec
- https://github.com/anthropics/skills/tree/e4bb5d960d87126ff3b3a8af1a104b7db67560ba/template
- https://github.com/openai/skills/tree/49f948faa9258a0c61caceaf225e179651397431/skills/.curated

## Update

`scripts/update-skills.sh` shallow-clones each upstream default branch, recopies the skill paths, drops CI config, lockfiles, `node_modules`, and zip build artifacts, and rewrites `skills/SOURCES.md` plus each `UPSTREAM.md`.

```bash
./scripts/update-skills.sh
```
