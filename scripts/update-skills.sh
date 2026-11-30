#!/usr/bin/env bash
# Re-sync vendored agent skills from upstream GitHub repositories.
#
# Copies plain files (not git submodules) into skills/<source>/, and trading
# collections into skills/trading/<source>/. Keeps each source's LICENSE/README
# beside the skills, and rewrites skills/SOURCES.md with the upstream URL,
# commit SHA, import date, and license.
#
# A skill is copied only when its license allows redistribution:
#   Apache-2.0, MIT, or CC-BY-4.0.
# Skills with no license, or with a non-permissive license, are omitted and
# listed in skills/SOURCES.md as link-only entries.
#
# Usage: scripts/update-skills.sh

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILLS_ROOT="$ROOT/skills"
WORKDIR="$(mktemp -d)"
OUT="$WORKDIR/out"
MANIFEST="$WORKDIR/manifest.md"
EXCLUSIONS="$WORKDIR/exclusions.md"
IMPORT_DATE="$(date -u +%Y-%m-%d)"

trap 'rm -rf "$WORKDIR"' EXIT

mkdir -p "$OUT"
: >"$MANIFEST"
: >"$EXCLUSIONS"

log() {
  printf '%s\n' "$*"
}

clone_repo() {
  local url="$1"
  local dest="$2"
  git clone --depth 1 --quiet "$url" "$dest"
  git -C "$dest" rev-parse HEAD
}

license_file_in() {
  local dir="$1"
  local candidate
  for candidate in \
    "$dir/LICENSE" \
    "$dir/LICENSE.txt" \
    "$dir/LICENSE.md" \
    "$dir/LICENSE.TXT" \
    "$dir/LICENCE" \
    "$dir/LICENCE.txt" \
    "$dir/COPYING"
  do
    if [[ -f "$candidate" ]]; then
      printf '%s' "$candidate"
      return 0
    fi
  done
  return 1
}

classify_text_file() {
  local file="$1"
  if grep -q -i "Figma Developer Terms" "$file"; then
    printf 'Figma-Developer-Terms'
  elif grep -q "Apache License" "$file"; then
    printf 'Apache-2.0'
  elif grep -q -i "MIT License" "$file" || grep -q -i "Permission is hereby granted, free of charge" "$file"; then
    printf 'MIT'
  elif grep -q -i "Creative Commons Attribution 4.0" "$file"; then
    printf 'CC-BY-4.0'
  else
    printf 'other'
  fi
}

is_permissive() {
  case "$1" in
    Apache-2.0 | MIT | CC-BY-4.0) return 0 ;;
    *) return 1 ;;
  esac
}

clean_copy() {
  local src="$1"
  local dest="$2"
  mkdir -p "$dest"
  cp -a "$src"/. "$dest"/
  rm -rf "$dest/.git" "$dest/node_modules" "$dest/.github"
  find "$dest" -type d \( -name node_modules -o -name __pycache__ -o -name .git \) -prune -exec rm -rf {} + || true
  find "$dest" -type f \( -name '*.zip' -o -name '.DS_Store' -o -name '.env' -o -name '*.pyc' \) -delete || true
}

count_skills() {
  local dir="$1"
  if [[ ! -d "$dir" ]]; then
    printf '0'
    return
  fi
  find "$dir" -name 'SKILL.md' -type f | wc -l | tr -d ' '
}

note_exclusion() {
  local source="$1"
  local path="$2"
  local reason="$3"
  printf -- '- **%s** `%s` — %s\n' "$source" "$path" "$reason" >>"$EXCLUSIONS"
}

write_upstream() {
  local dest="$1"
  local title="$2"
  local url="$3"
  local sha="$4"
  local license="$5"
  local paths="$6"
  local notes="$7"
  cat >"$dest/UPSTREAM.md" <<EOF
# $title

Vendored snapshot. Skill files are unmodified copies. See [../SOURCES.md](../SOURCES.md).

| | |
|---|---|
| Upstream | $url |
| Commit | \`$sha\` |
| Imported | $IMPORT_DATE |
| License | $license |
| Paths copied | $paths |

$notes
EOF
}

record_source() {
  local title="$1"
  local slug="$2"
  local url="$3"
  local sha="$4"
  local license="$5"
  local count="$6"
  local paths="$7"
  local notes="$8"
  cat >>"$MANIFEST" <<EOF
## $title

| | |
|---|---|
| Folder | [\`skills/$slug\`](./$slug) |
| Upstream | $url |
| Commit | \`$sha\` |
| Imported | $IMPORT_DATE |
| License | $license |
| Skills imported | $count |
| Paths copied | $paths |

$notes

EOF
}

# Copy every directory that contains SKILL.md, preserving the relative path.
# $inherited is used when a skill directory has no license file of its own.
# Pass "missing" to require a per-skill license.
sync_skill_tree() {
  local source_label="$1"
  local src_skills="$2"
  local dest_skills="$3"
  local inherited="$4"
  local skill_md skill_dir rel kind file reason
  mkdir -p "$dest_skills"
  while IFS= read -r -d '' skill_md; do
    skill_dir="$(dirname "$skill_md")"
    rel="${skill_dir#"$src_skills"/}"
    if file="$(license_file_in "$skill_dir")"; then
      kind="$(classify_text_file "$file")"
    else
      kind="$inherited"
    fi
    if is_permissive "$kind"; then
      mkdir -p "$dest_skills/$(dirname "$rel")"
      clean_copy "$skill_dir" "$dest_skills/$rel"
    else
      if [[ "$kind" == "missing" ]]; then
        reason="no LICENSE file, and the repository has no license that covers this skill"
      else
        reason="license is $kind, which does not grant permissive redistribution"
      fi
      note_exclusion "$source_label" "$rel" "$reason"
    fi
  done < <(find "$src_skills" -name 'SKILL.md' -type f -print0)
}

copy_root_files() {
  local src="$1"
  local dest="$2"
  shift 2
  local name
  for name in "$@"; do
    if [[ -f "$src/$name" ]]; then
      cp -a "$src/$name" "$dest/$name"
    fi
  done
}

readme_license_line() {
  local readme="$1"
  awk '
    /^## License[[:space:]]*$/ { found=1; next }
    /^## / { if (found) exit }
    found && NF { print; exit }
  ' "$readme" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//'
}

sync_mattpocock() {
  local url="https://github.com/mattpocock/skills"
  local src="$WORKDIR/mattpocock"
  local dest="$OUT/mattpocock"
  local sha
  log "sync mattpocock/skills"
  sha="$(clone_repo "$url" "$src")"
  local kind
  kind="$(classify_text_file "$src/LICENSE")"
  if ! is_permissive "$kind"; then
    note_exclusion "mattpocock/skills" "/" "root license is $kind"
    return
  fi
  mkdir -p "$dest"
  clean_copy "$src/skills" "$dest/skills"
  copy_root_files "$src" "$dest" LICENSE README.md
  local count
  count="$(count_skills "$dest")"
  local notes="Root license is MIT. The \`skills/\` tree is copied with its category folders (\`engineering\`, \`productivity\`, \`misc\`, \`in-progress\`, \`deprecated\`)."
  write_upstream "$dest" "Matt Pocock — skills" "$url" "$sha" "MIT" "\`skills/\`, \`LICENSE\`, \`README.md\`" "$notes"
  record_source "Matt Pocock" "mattpocock" "$url" "$sha" "MIT" "$count" "\`skills/\`, \`LICENSE\`, \`README.md\`" "$notes"
}

sync_addyosmani() {
  local url="https://github.com/addyosmani/agent-skills"
  local src="$WORKDIR/addyosmani"
  local dest="$OUT/addyosmani"
  local sha
  log "sync addyosmani/agent-skills"
  sha="$(clone_repo "$url" "$src")"
  local kind
  kind="$(classify_text_file "$src/LICENSE")"
  if ! is_permissive "$kind"; then
    note_exclusion "addyosmani/agent-skills" "/" "root license is $kind"
    return
  fi
  mkdir -p "$dest"
  clean_copy "$src/skills" "$dest/skills"
  copy_root_files "$src" "$dest" LICENSE README.md
  local count
  count="$(count_skills "$dest")"
  local notes="Root license is MIT. Only the \`skills/\` tree is vendored. Plugin manifests, hooks, evals, and docs are left upstream."
  write_upstream "$dest" "Addy Osmani — agent-skills" "$url" "$sha" "MIT" "\`skills/\`, \`LICENSE\`, \`README.md\`" "$notes"
  record_source "Addy Osmani" "addyosmani" "$url" "$sha" "MIT" "$count" "\`skills/\`, \`LICENSE\`, \`README.md\`" "$notes"
}

sync_superpowers() {
  local url="https://github.com/obra/superpowers"
  local src="$WORKDIR/superpowers"
  local dest="$OUT/superpowers"
  local sha
  log "sync obra/superpowers"
  sha="$(clone_repo "$url" "$src")"
  local kind
  kind="$(classify_text_file "$src/LICENSE")"
  if ! is_permissive "$kind"; then
    note_exclusion "obra/superpowers" "/" "root license is $kind"
    return
  fi
  mkdir -p "$dest"
  clean_copy "$src/skills" "$dest/skills"
  copy_root_files "$src" "$dest" LICENSE README.md
  local count
  count="$(count_skills "$dest")"
  local notes="Root license is MIT. This snapshot is the \`skills/\` portion. Plugin wrappers, hooks, tests, and release notes stay upstream. Cross-links inside the skills tree point at sibling skills and are preserved."
  write_upstream "$dest" "Jesse Vincent — superpowers" "$url" "$sha" "MIT" "\`skills/\`, \`LICENSE\`, \`README.md\`" "$notes"
  record_source "obra/superpowers" "superpowers" "$url" "$sha" "MIT" "$count" "\`skills/\`, \`LICENSE\`, \`README.md\`" "$notes"
}

sync_anthropics() {
  local url="https://github.com/anthropics/skills"
  local src="$WORKDIR/anthropics"
  local dest="$OUT/anthropics"
  local sha
  log "sync anthropics/skills"
  sha="$(clone_repo "$url" "$src")"
  mkdir -p "$dest"
  sync_skill_tree "anthropics/skills" "$src/skills" "$dest/skills" "missing"
  copy_root_files "$src" "$dest" README.md THIRD_PARTY_NOTICES.md
  # spec/ and template/ have no license file. Record them, do not copy them.
  note_exclusion "anthropics/skills" "spec/" "no LICENSE file (the spec page only links to agentskills.io)"
  note_exclusion "anthropics/skills" "template/" "no LICENSE file on the skill template"
  local count
  count="$(count_skills "$dest")"
  local doc_note=""
  local skill
  for skill in docx pdf pptx xlsx frontend-design; do
    if [[ -d "$dest/skills/$skill" ]]; then
      doc_note+="- \`$skill\` included under $(classify_text_file "$dest/skills/$skill/LICENSE.txt")"$'\n'
    else
      doc_note+="- \`$skill\` omitted; see exclusions"$'\n'
    fi
  done
  local notes
  notes="$(cat <<EOF
The repository has no root LICENSE. Each skill directory carries its own \`LICENSE.txt\`. Skills are copied only when that file is Apache-2.0, MIT, or CC-BY-4.0.

At this commit the document skills and frontend-design each ship an Apache-2.0 \`LICENSE.txt\` and are included:

$doc_note
\`README.md\` and \`THIRD_PARTY_NOTICES.md\` are included so the Apache notices travel with the snapshot.
EOF
)"
  write_upstream "$dest" "Anthropic — skills" "$url" "$sha" "Apache-2.0 per skill (see each skills/<name>/LICENSE.txt)" "\`skills/<name>/\` with a permissive LICENSE.txt, \`README.md\`, \`THIRD_PARTY_NOTICES.md\`" "$notes"
  record_source "Anthropic" "anthropics" "$url" "$sha" "Apache-2.0 per skill (no root LICENSE)" "$count" "permissive \`skills/<name>/\`, \`README.md\`, \`THIRD_PARTY_NOTICES.md\`" "$notes"
}

sync_tech_leads_club() {
  local url="https://github.com/tech-leads-club/agent-skills"
  local src="$WORKDIR/tech-leads-club"
  local dest="$OUT/tech-leads-club"
  local sha
  log "sync tech-leads-club/agent-skills"
  sha="$(clone_repo "$url" "$src")"
  local kind
  kind="$(classify_text_file "$src/LICENSE")"
  if ! is_permissive "$kind"; then
    note_exclusion "tech-leads-club/agent-skills" "/" "root license is $kind"
    return
  fi
  mkdir -p "$dest"
  # Skills with their own LICENSE.txt must pass the permissive check.
  # Skills without one inherit the repo grant: CC-BY-4.0 for SKILL.md text.
  sync_skill_tree "tech-leads-club/agent-skills" "$src/packages/skills-catalog/skills" "$dest/skills" "CC-BY-4.0"
  local meta
  for meta in _category.json deprecated.yaml; do
    if [[ -f "$src/packages/skills-catalog/skills/$meta" ]]; then
      cp -a "$src/packages/skills-catalog/skills/$meta" "$dest/skills/$meta"
    fi
  done
  copy_root_files "$src" "$dest" LICENSE README.md
  local count
  count="$(count_skills "$dest")"
  local notes
  notes="$(cat <<EOF
Upstream is a monorepo. The skills live at \`packages/skills-catalog/skills/\` and are vendored here as \`skills/\`, including the \`(category)/skill-name\` layout. The CLI, marketplace app, lockfile, and CI config are not copied.

The root \`LICENSE\` is dual: MIT for software, and [CC-BY-4.0](https://creativecommons.org/licenses/by/4.0/) for Tech Leads Club \`SKILL.md\` text. CC-BY-4.0 allows redistribution with attribution. Attribute Tech Leads Club and link to $url. These skill files are unmodified.

Third-party skills that ship their own \`LICENSE.txt\` keep that file. A third-party skill is copied only when that license is Apache-2.0, MIT, or CC-BY-4.0.
EOF
)"
  write_upstream "$dest" "Tech Leads Club — agent-skills" "$url" "$sha" "MIT (software) and CC-BY-4.0 (Tech Leads Club skill text); per-skill LICENSE.txt when present" "\`packages/skills-catalog/skills/\` → \`skills/\`, \`LICENSE\`, \`README.md\`" "$notes"
  record_source "Tech Leads Club" "tech-leads-club" "$url" "$sha" "MIT + CC-BY-4.0 (dual); per-skill LICENSE.txt when present" "$count" "\`packages/skills-catalog/skills/\` → \`skills/\`, \`LICENSE\`, \`README.md\`" "$notes"
}

sync_vercel() {
  local url="https://github.com/vercel-labs/agent-skills"
  local src="$WORKDIR/vercel-labs"
  local dest="$OUT/vercel-labs"
  local sha
  log "sync vercel-labs/agent-skills"
  sha="$(clone_repo "$url" "$src")"
  local declared
  declared="$(readme_license_line "$src/README.md" || true)"
  if [[ "$declared" != "MIT" && "$declared" != "MIT License" ]]; then
    note_exclusion "vercel-labs/agent-skills" "/" "no LICENSE file, and README license line is '${declared:-<empty>}'"
    record_source "Vercel Labs (link only)" "vercel-labs" "$url" "$sha" "not copied" "0" "(none)" "Not vendored. Upstream has no LICENSE file and the README license line is not a recognized permissive grant."
    return
  fi
  mkdir -p "$dest/skills"
  local skill_dir name kind file
  for skill_dir in "$src/skills"/*/; do
    [[ -d "$skill_dir" ]] || continue
    [[ -f "$skill_dir/SKILL.md" ]] || continue
    name="$(basename "$skill_dir")"
    if file="$(license_file_in "$skill_dir")"; then
      kind="$(classify_text_file "$file")"
    else
      kind="MIT"
    fi
    if is_permissive "$kind"; then
      clean_copy "$skill_dir" "$dest/skills/$name"
    else
      note_exclusion "vercel-labs/agent-skills" "skills/$name" "license is $kind"
    fi
  done
  copy_root_files "$src" "$dest" README.md
  local count
  count="$(count_skills "$dest")"
  local notes
  notes="$(cat <<EOF
Official Vercel Labs collection. Upstream publishes no \`LICENSE\` file. The README section "License" says MIT, and that README is vendored here so the grant stays with the files. Zip build artifacts, \`packages/\`, and CI config are not copied.

\`package.json\` sets \`"private": true\`, which only blocks npm publish. It is not a copyright license and is not vendored.
EOF
)"
  write_upstream "$dest" "Vercel Labs — agent-skills" "$url" "$sha" "MIT (declared in README.md; upstream ships no LICENSE file)" "\`skills/*/\` directories, \`README.md\`" "$notes"
  record_source "Vercel Labs" "vercel-labs" "$url" "$sha" "MIT (README declaration; no LICENSE file upstream)" "$count" "\`skills/*/\` directories, \`README.md\`" "$notes"
}

sync_openai() {
  local url="https://github.com/openai/skills"
  local src="$WORKDIR/openai"
  local dest="$OUT/openai"
  local sha
  log "sync openai/skills"
  sha="$(clone_repo "$url" "$src")"
  mkdir -p "$dest"
  sync_skill_tree "openai/skills" "$src/skills" "$dest/skills" "missing"
  copy_root_files "$src" "$dest" README.md
  local count
  count="$(count_skills "$dest")"
  local notes
  notes="$(cat <<EOF
Codex skills catalog. There is no root LICENSE. The README says each skill's license is the \`LICENSE.txt\` inside that skill. Skills are copied only when that file is Apache-2.0, MIT, or CC-BY-4.0.

The Figma skills point at the Figma Developer Terms instead of a permissive grant, so they are link-only. Notion skills in this snapshot are MIT and are included with their license file.
EOF
)"
  write_upstream "$dest" "OpenAI — skills" "$url" "$sha" "per skill (Apache-2.0 or MIT when copied)" "permissive skills under \`skills/.system\` and \`skills/.curated\`, plus \`README.md\`" "$notes"
  record_source "OpenAI" "openai" "$url" "$sha" "per skill (Apache-2.0 or MIT)" "$count" "permissive \`skills/.system\` and \`skills/.curated\`, \`README.md\`" "$notes"
}

prune_nonpermissive_skills() {
  local label="$1"
  local tree="$2"
  local skill_md skill_dir file kind rel
  [[ -d "$tree" ]] || return 0
  while IFS= read -r -d '' skill_md; do
    skill_dir="$(dirname "$skill_md")"
    if file="$(license_file_in "$skill_dir")"; then
      kind="$(classify_text_file "$file")"
      if ! is_permissive "$kind"; then
        rel="${skill_dir#"$tree"/}"
        note_exclusion "$label" "$rel" "license is $kind, which does not grant permissive redistribution"
        rm -rf "$skill_dir"
      fi
    fi
  done < <(find "$tree" -name 'SKILL.md' -type f -print0)
}

sync_trading_source() {
  local slug="$1"
  local title="$2"
  local url="$3"
  local mode="$4"
  local paths="$5"
  local notes="$6"
  local src="$WORKDIR/trading-$slug"
  local dest="$OUT/trading/$slug"
  local sha kind count
  log "sync trading/$slug"
  sha="$(clone_repo "$url" "$src")"
  if [[ ! -f "$src/LICENSE" ]]; then
    note_exclusion "$url" "/" "no LICENSE file"
    record_source "$title (link only)" "trading/$slug" "$url" "$sha" "not copied" "0" "(none)" "No LICENSE file, so the tree was not copied."
    return
  fi
  kind="$(classify_text_file "$src/LICENSE")"
  if ! is_permissive "$kind"; then
    note_exclusion "$url" "/" "root license is $kind"
    record_source "$title (link only)" "trading/$slug" "$url" "$sha" "$kind" "0" "(none)" "Root license is $kind, so the tree was not copied."
    return
  fi
  mkdir -p "$dest"
  case "$mode" in
    skills)
      clean_copy "$src/skills" "$dest/skills"
      ;;
    plugins)
      clean_copy "$src/plugins" "$dest/plugins"
      ;;
    root)
      local skill_dir name
      for skill_dir in "$src"/*/; do
        [[ -d "$skill_dir" ]] || continue
        [[ -f "${skill_dir}SKILL.md" ]] || continue
        name="$(basename "$skill_dir")"
        clean_copy "$skill_dir" "$dest/$name"
      done
      ;;
    zubair)
      clean_copy "$src/skills" "$dest/skills"
      clean_copy "$src/trade" "$dest/trade"
      clean_copy "$src/agents" "$dest/agents"
      mkdir -p "$dest/scripts"
      cp -a "$src/scripts/generate_trade_pdf.py" "$dest/scripts/generate_trade_pdf.py"
      ;;
    *)
      log "unknown trading mode: $mode"
      return 1
      ;;
  esac
  if [[ "$slug" == "tradermonty" && -f "$src/skills-index.yaml" ]]; then
    cp -a "$src/skills-index.yaml" "$dest/skills-index.yaml"
  fi
  copy_root_files "$src" "$dest" LICENSE README.md
  prune_nonpermissive_skills "$url" "$dest"
  count="$(count_skills "$dest")"
  write_upstream "$dest" "$title" "$url" "$sha" "$kind" "$paths" "$notes"
  record_source "$title" "trading/$slug" "$url" "$sha" "$kind" "$count" "$paths" "$notes"
}

sync_trading() {
  cat >>"$MANIFEST" <<EOF
## Trading

Finance, news, sentiment, screener, and market-analysis skills live under [\`skills/trading\`](./trading). Anthropic's and OpenAI's catalogs in this snapshot have no trading skills to move here.

Jake Schincariol's \`trader-skill\` and \`day-trader-skill\` share seven directory names (\`trader-alerts\`, \`trader-analyst\`, \`trader-broker\`, \`trader-budget\`, \`trader-news\`, \`trader-pelosi\`, \`trader-risk\`). The \`SKILL.md\` files differ (investing pack versus day-trading pack), so both copies are kept. No trading skill was byte-identical to a skill already vendored elsewhere in this repo. The \`skill-creator\` helpers bundled with himself65 and Awesome-finance-skills are not copies of \`anthropics/skills/skill-creator\`.

EOF
  sync_trading_source \
    "tradermonty" \
    "TraderMonty" \
    "https://github.com/tradermonty/claude-trading-skills" \
    "skills" \
    "\`skills/\`, \`skills-index.yaml\`, \`LICENSE\`, \`README.md\`" \
    "MIT. Equity and trader skills (screeners, calendars, charting, strategy). Copied the \`skills/\` tree and \`skills-index.yaml\`. \`examples/\`, \`skill-packages/\` (packaged duplicates), docs, and CI stay upstream. Chart images inside skill \`assets/\` folders stay, because those skills reference them."
  sync_trading_source \
    "himself65" \
    "Alex Yang — finance-skills" \
    "https://github.com/himself65/finance-skills" \
    "plugins" \
    "\`plugins/\`, \`LICENSE\`, \`README.md\`" \
    "MIT. Market analysis, sentiment, market-data readers, and social/news readers, kept under \`plugins/<group>/skills/\`. Lockfiles and the surrounding package tooling stay upstream."
  sync_trading_source \
    "awesome-finance-skills" \
    "AlphaEar — Awesome-finance-skills" \
    "https://github.com/RKiding/Awesome-finance-skills" \
    "skills" \
    "\`skills/\`, \`LICENSE\`, \`README.md\`" \
    "Apache-2.0. News, sentiment, stock data, and forecasting skills from the AlphaEar set published in this repository. The Kronos checkpoint under \`alphaear-predictor\` is included because that skill loads it. README figures and the repo test suite stay upstream."
  sync_trading_source \
    "trader-skill" \
    "Jake Schincariol — trader-skill" \
    "https://github.com/Jakeschincariol/trader-skill" \
    "root" \
    "top-level skill directories, \`LICENSE\`, \`README.md\`" \
    "MIT. Eleven investing skills (news, Congress filings, screener, risk, tax, rebalance). Skills sit at the repository root, so that layout is preserved. Tests and the Claude plugin manifest stay upstream. Seven names also exist in day-trader-skill with different text."
  sync_trading_source \
    "day-trader-skill" \
    "Jake Schincariol — day-trader-skill" \
    "https://github.com/Jakeschincariol/day-trader-skill" \
    "root" \
    "top-level skill directories, \`LICENSE\`, \`README.md\`" \
    "MIT. Eleven day-trading skills (scanner, news, entry, exit, replay). Skills sit at the repository root. Tests and the Claude plugin manifest stay upstream. Seven names also exist in trader-skill with different text."
  sync_trading_source \
    "ai-trading-claude" \
    "Zubair Trabzada — ai-trading-claude" \
    "https://github.com/zubair-trabzada/ai-trading-claude" \
    "zubair" \
    "\`skills/\`, \`trade/\`, \`agents/\`, \`scripts/generate_trade_pdf.py\`, \`LICENSE\`, \`README.md\`" \
    "MIT. Technical, fundamental, sentiment, options, and portfolio skills, plus the \`trade\` router skill. \`agents/\` holds the specialist prompts those skills use. \`scripts/generate_trade_pdf.py\` is the PDF helper the report skill calls."
}

write_sources() {
  local exclusions
  if [[ -s "$EXCLUSIONS" ]]; then
    exclusions="$(cat "$EXCLUSIONS")"
  else
    exclusions="None."
  fi
  cat >"$OUT/SOURCES.md" <<EOF
# Sources

Provenance for the vendored skills in this directory. Regenerated by [\`scripts/update-skills.sh\`](../scripts/update-skills.sh). Do not edit by hand.

Import date: **$IMPORT_DATE** (UTC).

A skill is copied only when redistribution is allowed under Apache-2.0, MIT, or CC-BY-4.0. Anything else is listed under exclusions and is not in the tree.

$(cat "$MANIFEST")

## Exclusions (link only)

These paths were not copied. Use the upstream tree at the commit named above.

$exclusions
EOF
}

publish() {
  mkdir -p "$SKILLS_ROOT"
  local slug
  for slug in mattpocock addyosmani superpowers anthropics tech-leads-club vercel-labs openai trading; do
    rm -rf "${SKILLS_ROOT:?}/$slug"
  done
  rm -f "$SKILLS_ROOT/SOURCES.md"
  cp -a "$OUT"/. "$SKILLS_ROOT"/
}

sync_mattpocock
sync_addyosmani
sync_superpowers
sync_anthropics
sync_tech_leads_club
sync_vercel
sync_openai
sync_trading
write_sources
publish

log "Imported skill counts:"
for slug in mattpocock addyosmani superpowers anthropics tech-leads-club vercel-labs openai; do
  printf '  %-18s %s\n' "$slug" "$(count_skills "$SKILLS_ROOT/$slug")"
done
log "Trading:"
for slug in tradermonty himself65 awesome-finance-skills trader-skill day-trader-skill ai-trading-claude; do
  printf '  %-24s %s\n' "$slug" "$(count_skills "$SKILLS_ROOT/trading/$slug")"
done
log "Wrote $SKILLS_ROOT/SOURCES.md"
