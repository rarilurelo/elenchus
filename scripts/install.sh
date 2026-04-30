#!/usr/bin/env bash
set -euo pipefail

DRY_RUN=0
ASSUME_YES=0
TARGET=""

usage() {
  cat <<EOF
Usage: $0 [--dry-run] [--yes] /path/to/target/repo

Installs Maieutics Codex skills and Custom Agents into the target repository.

Options:
  --dry-run    Show what would be copied without modifying the target.
  --yes        Skip confirmation prompts (non-interactive mode).

Files copied (target paths):
  .agents/skills/maieutics*/        (generated from skills/maieutics-* and skills/maieutics)
  .codex/agents/maieutics_*.toml
  .codex/config.toml                (skipped if exists)
  .maieutics/lenses.json            (skipped if exists)

The installer does NOT modify the target's AGENTS.md.
A merge candidate is shown at the end; merge manually if desired.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) DRY_RUN=1; shift;;
    --yes|-y) ASSUME_YES=1; shift;;
    -h|--help) usage; exit 0;;
    -*) echo "unknown option: $1" >&2; usage; exit 1;;
    *) TARGET="$1"; shift;;
  esac
done

if [[ -z "$TARGET" ]]; then
  echo "error: target path required" >&2
  usage
  exit 1
fi

if [[ ! -d "$TARGET" ]]; then
  echo "error: target is not a directory: $TARGET" >&2
  exit 1
fi

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TARGET_DIR="$(cd "$TARGET" && pwd)"

confirm() {
  local prompt="$1"
  if (( ASSUME_YES )); then return 0; fi
  local ans
  read -r -p "$prompt [y/N]: " ans
  [[ "$ans" =~ ^[Yy]$ ]]
}

# print a quoted representation of a command for dry-run (no eval)
fmt_cmd() {
  local out=""
  local arg
  for arg in "$@"; do
    out+="$(printf ' %q' "$arg")"
  done
  printf '%s' "${out# }"
}

# run a command (or print it under --dry-run); never uses eval
run() {
  if (( DRY_RUN )); then
    echo "[dry-run] $(fmt_cmd "$@")"
  else
    "$@"
  fi
}

echo "Installing Maieutics Codex package"
echo "  source: $ROOT_DIR"
echo "  target: $TARGET_DIR"
(( DRY_RUN )) && echo "  mode:   dry-run (no changes will be made)"
echo

# 1. .agents/skills/maieutics* を skills/maieutics* から生成
SKILLS_TARGET="$TARGET_DIR/.agents/skills"
SKIP_SKILLS=0
if [[ -d "$SKILLS_TARGET" ]]; then
  echo "Existing $SKILLS_TARGET found. Maieutics skills under it may be overwritten."
  if ! confirm "Proceed with overwrite of any existing maieutics* skills under $SKILLS_TARGET?"; then
    echo "skipping skills installation"
    SKIP_SKILLS=1
  fi
fi
if (( ! SKIP_SKILLS )); then
  run mkdir -p "$SKILLS_TARGET"
  # Explicit allowlist of Codex skill directories (avoids picking up the existing
  # Claude `maieutics-orientation` skill, which shares the same `maieutics-*` prefix).
  # Keep this list in sync with skills/maieutics* additions in the source repo.
  CODEX_SKILL_DIRS=(
    "maieutics"
    "maieutics-inquiry"
    "maieutics-worktree"
    "maieutics-execution-planning"
    "maieutics-delegated-execution"
    "maieutics-guided-execution"
    "maieutics-feedback-reconciliation"
    "maieutics-branch-closing"
  )
  for name in "${CODEX_SKILL_DIRS[@]}"; do
    src="$ROOT_DIR/skills/$name"
    [[ -d "$src" ]] || continue
    dest="$SKILLS_TARGET/$name"
    if [[ -e "$dest" ]]; then
      run rm -rf "$dest"
    fi
    run cp -R "$src" "$dest"
  done
fi

# 2. .codex/agents/maieutics_*.toml
AGENTS_TARGET="$TARGET_DIR/.codex/agents"
run mkdir -p "$AGENTS_TARGET"
shopt -s nullglob
for src in "$ROOT_DIR"/.codex/agents/maieutics_*.toml; do
  [[ -f "$src" ]] || continue
  name="$(basename "$src")"
  dest="$AGENTS_TARGET/$name"
  if [[ -f "$dest" ]] && (( ! ASSUME_YES )); then
    if ! confirm "Overwrite $dest?"; then
      echo "  skip $name"
      continue
    fi
  fi
  run cp "$src" "$dest"
done
shopt -u nullglob

# 3. .codex/config.toml (既存 skip)
run mkdir -p "$TARGET_DIR/.codex"
CFG_TARGET="$TARGET_DIR/.codex/config.toml"
if [[ -f "$CFG_TARGET" ]]; then
  echo "Existing $CFG_TARGET found; leaving it unchanged."
  echo "  Consider adding: [agents] max_threads = 6 / max_depth = 1"
else
  run cp "$ROOT_DIR/.codex/config.toml" "$CFG_TARGET"
fi

# 4. .maieutics/lenses.json (既存 skip)
run mkdir -p "$TARGET_DIR/.maieutics"
LENS_TARGET="$TARGET_DIR/.maieutics/lenses.json"
if [[ -f "$LENS_TARGET" ]]; then
  echo "Existing $LENS_TARGET found; leaving it unchanged."
else
  run cp "$ROOT_DIR/.maieutics/lenses.json" "$LENS_TARGET"
fi

# 5. AGENTS.md は触らない
echo
echo "Maieutics rules for Codex are documented in:"
echo "  $ROOT_DIR/AGENTS.md"
echo "Merge relevant sections into $TARGET_DIR/AGENTS.md manually if you want implicit Maieutics behavior."

echo
if (( DRY_RUN )); then
  echo "Dry run complete."
else
  echo "Installed Maieutics Codex package into $TARGET_DIR"
fi
