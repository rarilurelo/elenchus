# AGENTS.md (Codex sessions)

> **Scope:** This file governs Codex sessions in this repository. Claude Code uses a separate `SessionStart` hook (see `hooks/`) and is not driven by this file.

# Maieutics operating rules for Codex

Use Maieutics for feature work, behavior changes, product/design decisions, refactors that affect behavior, multi-step implementation, and external feedback reconciliation unless the user explicitly asks to bypass it.

When Maieutics applies:

1. Start with `$maieutics` or `$maieutics-inquiry`; do not jump directly into implementation.
2. Create an isolated git worktree early, before writing inquiry/design/plan artifacts.
3. Treat the Inquiry Record as the authoritative source for user intent.
4. Use project-local `.maieutics/lenses.json` when present; otherwise use the bundled default lenses (`skills/maieutics/references/lenses.default.json`).
5. Keep the main session lean. Delegate lens questioning, reviews, and task implementation to the configured Codex custom agents under `.codex/agents/`.
6. If a required custom agent is unavailable, fails, times out, returns malformed output, cannot read required artifacts, or reports `needs-user-input` / `blocked`, stop the current stage and escalate to the user. Do not silently switch to another execution path.
7. Do not silently promote reviewer feedback or assumptions into user decisions. Ask the user when a decision changes scope, behavior, risk, or acceptance criteria.
8. Do not finish a review loop while Critical or Important findings remain. Escalate if repeated fix attempts do not resolve them.
9. Do not merge, open a PR, delete a branch, or discard a worktree without explicit user confirmation.

For urgent one-line fixes, user-specified bypasses, or pure read-only questions, Maieutics can be skipped.

## Codex custom agents (under `.codex/agents/`)

- `maieutics_lens_questioner` — read-only single-lens question generator
- `maieutics_plan_reviewer` — read-only plan reviewer
- `maieutics_task_implementer` — workspace-write implementer (one task only; no dependency install / no remote git / no work outside the worktree)
- `maieutics_spec_reviewer` — read-only spec compliance reviewer
- `maieutics_quality_reviewer` — read-only quality reviewer
- `maieutics_implementation_reviewer` — read-only final branch reviewer
- `maieutics_feedback_reconciler` — read-only external feedback reconciler

## Repo-local install

Use `scripts/install.sh` to install this Maieutics package into a target repository (Codex skills, custom agents, root `.maieutics/lenses.json`, and `.codex/config.toml`). The installer supports `--dry-run` and prompts for confirmation before any overwrite. It does NOT touch the target's `AGENTS.md`; merge the relevant rules manually.

> Note (Q14): Codex plugin packaging is intentionally not provided in this repository. `scripts/install.sh` is the only supported install path. If Codex plugin distribution is needed in the future, it will be re-evaluated in a separate inquiry.
