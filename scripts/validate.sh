#!/usr/bin/env bash
set -uo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

VERBOSE=0
[[ "${1:-}" == "--verbose" ]] && VERBOSE=1

FAIL_COUNT=0
log_ok() { (( VERBOSE )) && echo "  OK   $*"; }
log_fail() { echo "  FAIL $*" >&2; FAIL_COUNT=$((FAIL_COUNT+1)); }
log_skip() { echo "  SKIP $*"; }

# 0a. Required-file presence (R2 fix; missing file = FAIL)
echo "== Required files present =="
REQUIRED_FILES=(
  ".gitignore"
  ".codex/config.toml"
  ".codex/agents/maieutics_lens_questioner.toml"
  ".codex/agents/maieutics_plan_reviewer.toml"
  ".codex/agents/maieutics_task_implementer.toml"
  ".codex/agents/maieutics_spec_reviewer.toml"
  ".codex/agents/maieutics_quality_reviewer.toml"
  ".codex/agents/maieutics_implementation_reviewer.toml"
  ".codex/agents/maieutics_feedback_reconciler.toml"
  ".maieutics/lenses.json"
  "AGENTS.md"
  "MIGRATION_NOTES.md"
  "README.codex.md"
  "README.codex.en.md"
  "README.md"
  "README.en.md"
  "skills/maieutics/SKILL.md"
  "skills/maieutics/references/lenses.default.json"
  "skills/maieutics/references/templates/inquiry-record-template.md"
  "skills/maieutics/references/templates/design-synthesis-template.md"
  "skills/maieutics/references/templates/execution-plan-template.md"
  "skills/maieutics/references/templates/plan-review-record-template.md"
  "skills/maieutics/references/templates/implementation-review-record-template.md"
  "skills/maieutics/references/templates/feedback-record-template.md"
  "skills/maieutics/references/prompts/question-generator.md"
  "skills/maieutics/references/prompts/plan-reviewer.md"
  "skills/maieutics/references/prompts/implementation-reviewer.md"
  "skills/maieutics/references/prompts/spec-reviewer.md"
  "skills/maieutics/references/prompts/quality-reviewer.md"
  "skills/maieutics/references/prompts/feedback-reconciler.md"
  "skills/maieutics-inquiry/SKILL.md"
  "skills/maieutics-execution-planning/SKILL.md"
  "skills/maieutics-delegated-execution/SKILL.md"
  "skills/maieutics-guided-execution/SKILL.md"
  "skills/maieutics-worktree/SKILL.md"
  "skills/maieutics-feedback-reconciliation/SKILL.md"
  "skills/maieutics-branch-closing/SKILL.md"
  "scripts/install.sh"
  "scripts/validate.sh"
  "docs/schemas/lenses.v2.schema.json"
)
# Note (Q14): Codex plugin packaging is dropped, so .codex-plugin/, examples/marketplace.json,
# and skills/maieutics/agents/openai.yaml are NOT required (and should not exist).
for f in "${REQUIRED_FILES[@]}"; do
  if [[ -f "$f" ]]; then
    log_ok "present $f"
  else
    log_fail "missing required file: $f"
  fi
done

# 0b. Forbidden artifacts (R2 fix; presence in tracked tree = FAIL)
echo "== Forbidden artifacts absent =="
FORBIDDEN_FILES=(
  "AGENTS.maieutics.md"
  "CHECKSUMS.sha256"
  ".codex-plugin/plugin.json"
  "examples/marketplace.json"
  "skills/maieutics/agents/openai.yaml"
)
for f in "${FORBIDDEN_FILES[@]}"; do
  if [[ -f "$f" ]]; then
    log_fail "forbidden file present: $f (must be removed; see Inquiry Record F1=1 / Q12=1)"
  else
    log_ok "absent $f"
  fi
done
# .agents/skills should not be tracked by git (Q4=a). Local presence (e.g. installer test artifact) is OK; git tracking is not.
if git ls-files --error-unmatch .agents/skills 2>/dev/null > /dev/null; then
  log_fail "forbidden tracked path: .agents/skills/ (must not be committed; Q4=a)"
else
  log_ok "absent (untracked) .agents/skills/"
fi

# 0c. Stale references in tracked text content (R3 fix from Round 4)
# Forbid mentions of removed/forbidden artifacts in tracked source content,
# except in files explicitly allowed to discuss them (MIGRATION_NOTES, plan review records).
echo "== Stale references in tracked content =="
STALE_PATTERNS=(
  "AGENTS.maieutics.md"
  "CHECKSUMS.sha256"
  ".codex-plugin/"
  "examples/marketplace.json"
  "skills/maieutics/agents/openai.yaml"
)
# Files allowed to mention the patterns (historical / explanatory):
ALLOWED_REFERENCING_FILES=(
  "MIGRATION_NOTES.md"
  "docs/plans/2026-04-30-codex-maieutics-inquiry-record.md"
  "docs/plans/2026-04-30-codex-maieutics-design-synthesis.md"
  "docs/plans/2026-04-30-codex-maieutics-plan-review-record.md"
  "docs/plans/2026-04-30-codex-maieutics-execution-plan.md"
  "docs/plans/2026-04-30-codex-maieutics-implementation-review-record.md"
  "scripts/validate.sh"
)
allowed_re_match() {
  local f="$1"
  local a
  for a in "${ALLOWED_REFERENCING_FILES[@]}"; do
    [[ "$f" == "$a" ]] && return 0
  done
  return 1
}
# Iterate tracked files only (use git ls-files; if not in a git repo, skip with SKIP)
if git rev-parse --git-dir >/dev/null 2>&1; then
  while IFS= read -r tracked; do
    [[ -f "$tracked" ]] || continue
    case "$tracked" in
      *.md|*.sh|*.toml|*.json|*.yaml|*.yml) ;;
      *) continue;;
    esac
    if allowed_re_match "$tracked"; then continue; fi
    for pat in "${STALE_PATTERNS[@]}"; do
      if grep -F -q -- "$pat" "$tracked"; then
        log_fail "stale reference '$pat' in $tracked (forbidden in tracked content; allow-list: MIGRATION_NOTES.md, docs/plans/*, scripts/validate.sh)"
      fi
    done
    # `.agents/skills` mention is OK in install.sh (it generates that path) and README.codex.* (documents installer behavior)
    case "$tracked" in
      scripts/install.sh|README.codex.md|README.codex.en.md|AGENTS.md) ;;
      *)
        if grep -F -q -- ".agents/skills" "$tracked"; then
          log_fail "stale reference '.agents/skills' in $tracked (forbidden outside install.sh / README.codex.* / AGENTS.md)"
        fi
        ;;
    esac
  done < <(git ls-files)
else
  log_skip "stale reference check (not in a git repository)"
fi

# 1. JSON parse (Python 標準ライブラリのみ使用)
echo "== JSON parse =="
JSON_FILES=(
  ".maieutics/lenses.json"
  "skills/maieutics/references/lenses.default.json"
  "docs/schemas/lenses.v2.schema.json"
)
# Note (Q14): .codex-plugin/plugin.json と examples/marketplace.json は drop された
for f in "${JSON_FILES[@]}"; do
  [[ -f "$f" ]] || { log_fail "missing $f"; continue; }
  if python3 -m json.tool < "$f" > /dev/null 2>&1; then
    log_ok "json $f"
  else
    log_fail "json parse $f"
  fi
done

# 2. TOML parse (Python 3.11+ tomllib, 標準ライブラリ)
echo "== TOML parse =="
shopt -s nullglob
TOML_FILES=( .codex/config.toml .codex/agents/maieutics_*.toml )
shopt -u nullglob
for f in "${TOML_FILES[@]}"; do
  [[ -f "$f" ]] || { log_fail "missing $f"; continue; }
  if python3 -c "import sys, tomllib; tomllib.load(open(sys.argv[1], 'rb'))" "$f" 2>/dev/null; then
    log_ok "toml $f"
  else
    log_fail "toml parse $f"
  fi
done

# 3. YAML basic structure check — Q14 で plugin packaging drop に伴い対象ファイルなし
echo "== YAML basic structure =="
log_skip "no YAML files to validate (Q14: openai.yaml dropped with plugin packaging)"

# 4. Bash syntax check
echo "== Bash syntax =="
for f in scripts/install.sh scripts/validate.sh; do
  [[ -f "$f" ]] || { log_fail "missing $f"; continue; }
  if bash -n "$f"; then
    log_ok "bash $f"
  else
    log_fail "bash syntax $f"
  fi
done

# 5. Generic Markdown relative-link scanner (R4 fix from Round 4)
# Walk all tracked .md files, extract Markdown links, filter external/anchor,
# resolve relative paths from each file's directory, and FAIL on missing local targets.
echo "== Markdown relative links =="
md_link_check() {
  local mdfile="$1"
  local dir
  dir="$(dirname "$mdfile")"
  # Use python3 for robust extraction; stdlib only
  python3 - "$mdfile" "$dir" <<'PYEOF'
import re, sys, os
mdfile, basedir = sys.argv[1], sys.argv[2]
with open(mdfile, encoding="utf-8", errors="replace") as f:
    text = f.read()
# Inline links: [text](target)  — exclude images? include both
# Reference links: [text]: target
inline = re.findall(r'(?<!\!)\[[^\]]*\]\(([^)\s]+)(?:\s+"[^"]*")?\)', text)
reflink = re.findall(r'^\s*\[[^\]]+\]:\s*(\S+)', text, flags=re.MULTILINE)
links = inline + reflink
fail = 0
for raw in links:
    target = raw.split('#', 1)[0].strip()
    if not target:
        continue
    # external / scheme
    if re.match(r'^(?:[a-zA-Z][a-zA-Z0-9+.-]*:)', target):
        continue
    # absolute paths inside the link (uncommon in our docs)
    candidate = target if os.path.isabs(target) else os.path.normpath(os.path.join(basedir, target))
    if not os.path.exists(candidate):
        print(f"MISSING {mdfile} -> {raw} (resolved: {candidate})")
        fail += 1
sys.exit(1 if fail else 0)
PYEOF
}
if git rev-parse --git-dir >/dev/null 2>&1; then
  while IFS= read -r mdfile; do
    [[ -f "$mdfile" ]] || continue
    # Skip docs/plans/*.md: these contain illustrative quoted links (e.g. README.md
    # contents being prepared) that resolve relative to the future README locations,
    # not to docs/plans/. The plans are meta-documents, not navigable docs.
    case "$mdfile" in
      docs/plans/*.md) log_skip "links $mdfile (plan/review meta-document)"; continue;;
    esac
    out=$(md_link_check "$mdfile" 2>&1) || true
    if [[ -z "$out" ]]; then
      log_ok "links $mdfile"
    else
      while IFS= read -r line; do
        [[ -z "$line" ]] && continue
        log_fail "$line"
      done <<< "$out"
    fi
  done < <(git ls-files '*.md')
else
  log_skip "markdown link scan (not in a git repository)"
fi

# 6. Custom Agent 名 vs SKILL.md / AGENTS.md 内 grep
echo "== Custom Agent name consistency =="
declare -a AGENT_NAMES
shopt -s nullglob
for toml in .codex/agents/maieutics_*.toml; do
  [[ -f "$toml" ]] || continue
  n=$(grep -E '^name = ' "$toml" | head -1 | sed -E 's/name = "(.+)"/\1/')
  AGENT_NAMES+=("$n")
done
shopt -u nullglob
shopt -s nullglob
SKILL_FILES=( skills/maieutics*/SKILL.md )
shopt -u nullglob
for n in "${AGENT_NAMES[@]}"; do
  found=0
  for sf in "${SKILL_FILES[@]}" AGENTS.md; do
    [[ -f "$sf" ]] || continue
    if grep -q "$n" "$sf" 2>/dev/null; then
      found=1
      break
    fi
  done
  if (( found )); then
    log_ok "agent $n referenced"
  else
    log_fail "agent $n not referenced in any SKILL.md or AGENTS.md"
  fi
done

# 7. Lenses schema (v2) 適合 — jsonschema は optional, 不在でも全体 pass
echo "== Lenses schema (v2) =="
if python3 -c "import jsonschema" 2>/dev/null; then
  for f in .maieutics/lenses.json skills/maieutics/references/lenses.default.json; do
    [[ -f "$f" ]] || continue
    if python3 -c "
import json, sys, jsonschema
s = json.load(open('docs/schemas/lenses.v2.schema.json'))
d = json.load(open(sys.argv[1]))
jsonschema.validate(d, s)
" "$f" 2>/dev/null; then
      log_ok "schema v2 $f"
    else
      log_fail "schema v2 $f"
    fi
  done
else
  log_skip "schema validation (jsonschema unavailable; optional check)"
fi

# 8. Top README に Codex section があるか
echo "== Top README Codex section =="
for r in README.md README.en.md; do
  [[ -f "$r" ]] || { log_fail "missing $r"; continue; }
  if grep -qi 'README.codex' "$r"; then
    log_ok "Codex section in $r"
  else
    log_fail "no Codex section in $r"
  fi
done

# 9. (Q14: section 9 plugin-only caveat is removed; plugin packaging is dropped entirely)
echo "== Plugin caveat (skipped: Q14 dropped Codex plugin packaging) =="
log_skip "plugin caveat check no longer applies (Q14)"

# 9b. Installer skills allowlist sanity (Round 12 fix)
# The installer must NOT pick up the existing Claude `maieutics-orientation` skill.
# Verify the Codex install allowlist is explicit and does not contain `maieutics-orientation`.
echo "== Installer skills allowlist =="
if [[ -f scripts/install.sh ]]; then
  if grep -qE 'CODEX_SKILL_DIRS=\(' scripts/install.sh; then
    log_ok "install.sh uses CODEX_SKILL_DIRS allowlist"
  else
    log_fail "install.sh missing CODEX_SKILL_DIRS allowlist (Round 12 R1)"
  fi
  if grep -qE '"maieutics-orientation"' scripts/install.sh; then
    log_fail "install.sh allowlist must NOT include 'maieutics-orientation' (Claude skill)"
  else
    log_ok "install.sh does not include Claude maieutics-orientation"
  fi
fi
# Dry-run smoke into a temp dir; assert maieutics-orientation does NOT appear in copy targets
if [[ -x scripts/install.sh ]]; then
  TMP_SMOKE="$(mktemp -d)"
  smoke_out=$(bash scripts/install.sh --dry-run "$TMP_SMOKE" 2>&1 || true)
  if grep -qE 'maieutics-orientation' <<< "$smoke_out"; then
    log_fail "installer dry-run output mentions 'maieutics-orientation' (Claude leak risk)"
  else
    log_ok "installer dry-run does not include 'maieutics-orientation'"
  fi
  rm -rf "$TMP_SMOKE"
fi

# 10. README.codex.* and AGENTS.md document the manual AGENTS.md merge step (R2 fix from Round 4)
# bash 3.2 (macOS default) lacks associative array support, so use parallel arrays + case.
echo "== Manual AGENTS.md merge guidance =="
MERGE_FILES=("README.codex.md" "README.codex.en.md")
for f in "${MERGE_FILES[@]}"; do
  case "$f" in
    "README.codex.md")
      pattern="AGENTS\\.md.*merge|AGENTS\\.md.*手動.*マージ|AGENTS\\.md.*マージ"
      ;;
    "README.codex.en.md")
      pattern="merge.*AGENTS\\.md|AGENTS\\.md.*manually|manual.*merge.*AGENTS"
      ;;
    *)
      pattern=""
      ;;
  esac
  [[ -f "$f" ]] || { log_fail "missing $f"; continue; }
  if grep -qiE "$pattern" "$f"; then
    log_ok "manual merge guidance in $f"
  else
    log_fail "$f does not document the manual AGENTS.md merge step (R2)"
  fi
done
# install.sh prints the merge guidance (Task 42 ensures this; we double-check the file content here)
if [[ -f scripts/install.sh ]]; then
  if grep -qE 'Merge relevant sections into.*AGENTS\.md manually' scripts/install.sh; then
    log_ok "install.sh prints merge guidance"
  else
    log_fail "scripts/install.sh does not print the manual AGENTS.md merge guidance (R2)"
  fi
fi

echo
if (( FAIL_COUNT > 0 )); then
  echo "FAIL: $FAIL_COUNT issue(s)" >&2
  exit 1
else
  echo "All checks passed."
fi
