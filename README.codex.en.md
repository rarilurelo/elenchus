# Maieutics for Codex (detailed)

This file is the Codex-specific detailed README of the `maieutics` repository. If you are coming from the top-level `README.en.md`, see the Codex section there first. Japanese version: [README.codex.md](README.codex.md).

In addition to the Claude Code edition of Maieutics, this repository ships skills, Custom Agents, and operating rules to use Codex as the main session. Claude Code and Codex editions are not forced to share — the only intentional shared point is the root `.maieutics/lenses.json` (v2 schema).

This edition is **SubAgent / Custom Agent first**. If a required Custom Agent is unavailable, fails, returns malformed output, or cannot read required artifacts, the main session does NOT silently switch paths — it stops and escalates to the user (Q7=1 strict failure policy).

## Goal

Maieutics is a "question-first" workflow. Instead of jumping from a user request straight into code, it runs Socratic questioning across multiple lenses, builds an Inquiry Record, then proceeds through design, planning, implementation, review, and branch closing.

In a Codex main session, use it like this:

```text
$maieutics Please run Maieutics inquiry before implementing this feature.
```

To target individual stages explicitly:

```text
$maieutics-inquiry <request>
$maieutics-execution-planning Build an execution plan from the approved design
$maieutics-delegated-execution Execute the approved plan via subagents
$maieutics-feedback-reconciliation Reconcile external review feedback
$maieutics-branch-closing Prepare to close this branch
```

## What ships

```text
skills/maieutics/                  Codex orientation skill + shared references
skills/maieutics-*/                Stage skills (inquiry, worktree, execution-planning, delegated-execution, guided-execution, feedback-reconciliation, branch-closing)
.codex/agents/maieutics_*.toml     Codex Custom Agents (lens_questioner, plan_reviewer, task_implementer, spec_reviewer, quality_reviewer, implementation_reviewer, feedback_reconciler)
.codex/config.toml                 Recommended subagent settings ([agents] max_threads, max_depth)
.maieutics/lenses.json             Shared lenses config (v2 schema, root override; read by both Claude and Codex)
AGENTS.md                          Operating rules for Codex sessions (Codex-only scope)
scripts/install.sh                 Safeguarded repo-local installer for skills / agents
scripts/validate.sh                Dependency-free static validation script
docs/schemas/lenses.v2.schema.json lenses v2 schema (used optionally by validate.sh)
MIGRATION_NOTES.md                 Notes on porting from the Codex draft (`the upstream codex-port draft`)
```

> Note: `.agents/skills/maieutics*` is generated **inside the target repo by the installer** — it is not tracked in this source repository. The source-of-truth lives at `skills/maieutics*`.

## Install: `scripts/install.sh` (the only supported path)

`scripts/install.sh` is the only sanctioned way to install the Codex edition into a target repo. Codex plugin packaging (Codex plugin manifest, local marketplace examples) is intentionally not bundled in this pass (Q14; see the Note at the end of this file).

Against the target repo:

```bash
# Sanity-check first with a dry run
bash scripts/install.sh --dry-run /path/to/your/repo

# Then run the actual install
bash scripts/install.sh /path/to/your/repo

# Non-interactive mode (skip overwrite prompts; CI etc.)
bash scripts/install.sh --yes /path/to/your/repo
```

Options:

- `--dry-run`: only show what would be copied; do not modify the target.
- `--yes` / `-y`: skip overwrite confirmation prompts (non-interactive).

`install.sh` copies the following into the target:

```text
/path/to/your/repo/.agents/skills/maieutics*    # generated from this source's skills/maieutics*
/path/to/your/repo/.codex/agents/maieutics_*.toml
/path/to/your/repo/.codex/config.toml           # left untouched if it already exists
/path/to/your/repo/.maieutics/lenses.json       # left untouched if it already exists
```

The installer **does NOT write to the target's `AGENTS.md`**. This is deliberate — to avoid clobbering the user's existing `AGENTS.md` and to let the user explicitly decide where Codex-specific rules live.

### Merge `AGENTS.md` manually into the target repo

You must merge `AGENTS.md` manually because the installer never writes it.

1. If the target repo has no `AGENTS.md` yet: copy this repository's `AGENTS.md` into the target, or paste its contents.
2. If the target repo already has an `AGENTS.md`: append the "Maieutics operating rules for Codex" section of this repository's `AGENTS.md` into the target's existing `AGENTS.md`. Codex reads `AGENTS.md` at session start, so this enables implicit Maieutics triggering.
3. After the manual merge of `AGENTS.md`, verify with `$maieutics`.

## Validation

Static validation is consolidated in `scripts/validate.sh`, which has no external dependencies.

```bash
bash scripts/validate.sh --verbose
```

Checks:

- Required files present (`.codex/agents/*.toml`, `skills/maieutics*/SKILL.md`, `.maieutics/lenses.json`, etc.)
- Forbidden files absent (sidecar AGENTS rule file, checksums manifest, dropped plugin manifest paths, etc.)
- JSON / TOML / Bash syntax parsing
- Markdown relative links resolve
- Custom Agent names are referenced from at least one SKILL.md or AGENTS.md
- (optional) lenses v2 schema conformance (only when `jsonschema` is available)
- Top-level READMEs have a Codex section
- `install.sh` uses an explicit `CODEX_SKILL_DIRS` allowlist

`SKIP` (e.g., `jsonschema` not installed) is treated as pass. Any `FAIL` blocks completion.

## Recommended usage

1. Start Codex in the root of the target repo.
2. Explicitly invoke `$maieutics` or `$maieutics-inquiry`.
3. Maieutics first creates a `git worktree`, then `docs/plans/YYYY-MM-DD-<topic>-inquiry-record.md`.
4. Lens questioning, design, planning, and review are delegated to Codex Custom Agents.
5. The main session focuses on dialogue with the user, durable artifact updates, approval gates, and SubAgent failure escalation.

## SubAgent failure handling

If any of the following happens, stop the current stage:

- A required Custom Agent is missing or cannot be invoked
- A Custom Agent fails, times out, returns empty output, or returns malformed output
- A Custom Agent cannot read a required artifact
- A Custom Agent reports `needs-user-input` / `blocked`

The main session does NOT silently switch to another worker or self-execute. Show the following to the user and wait for explicit instructions:

```text
- failed agent name
- target task / lens / review
- artifact paths supplied to the agent
- failure description and remaining risks
- recommended options: retry / continue manually in main session / revise plan / abort
```

## Differences from the Claude Code edition

- Explicit skill loading via Claude Code's `Skill` tool is replaced by Codex's `$skill`, implicit skill matching, and `AGENTS.md`.
- Claude Code SubAgents (Task/Agent) are replaced by Codex Custom Agents (`.codex/agents/*.toml`).
- In a Codex main session, delegation is unified through native Custom Agents — no external worker path is bundled.
- Review rounds are not capped by a fixed count; instead, the user is asked whether to continue every 5 rounds. Critical / Important findings escalate to the user instead of being silently completed.
- The Codex `maieutics_task_implementer` carries a Claude-equivalent safety contract (no dependency install, no remote git, no work outside the worktree, no scope changes).

## Why Codex plugin packaging is not bundled (Q14)

In this pass, the Codex plugin manifest and the local marketplace example are **intentionally not bundled** (Inquiry Q14). Reasoning:

- The primary distribution channel is repo-local install via `scripts/install.sh` (Q2=b); we want to stabilize that first.
- Plugin packaging would entail its own inquiry (versioning, distribution channel, compatibility), so it is deferred to a separate pass.

If Codex plugin distribution becomes necessary in the future, it will be revisited via a separate inquiry / design / plan.

## Caveat

This package was prepared from the official documentation, the provided Claude Code execution traces, and the existing maieutics implementation as the Codex edition. Static integrity of Markdown / TOML / JSON / Bash is verified by `scripts/validate.sh`, but end-to-end execution against the actual Codex CLI is out of scope for this pass.
