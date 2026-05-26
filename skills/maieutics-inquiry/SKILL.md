---
name: maieutics-inquiry
description: Start Maieutics inquiry before implementation. Use for new feature requests, behavior changes, design work, unclear requirements, or any creative coding task.
---

# Maieutics Inquiry

Turn the user's request into an approved design without jumping to implementation.

## Required artifacts

- Lenses config: prefer `.maieutics/lenses.json`; otherwise `../maieutics/references/lenses.default.json`
- Inquiry Record template: `../maieutics/references/templates/inquiry-record-template.md`
- Design Synthesis template: `../maieutics/references/templates/design-synthesis-template.md`
- Question prompt: `../maieutics/references/prompts/question-generator.md`

## Steps

1. **Explore project context.** Inspect repo structure, docs, tests, and recent conventions. Keep the summary short.
2. **Create isolated workspace.** Use `$maieutics-worktree` before writing durable artifacts. Branch name should derive from the user's topic.
3. **Pass the worktree verification gate.** Before creating or editing any durable artifact, confirm:
   - current `pwd`
   - `git rev-parse --show-toplevel`
   - `git branch --show-current`
   - `git worktree list --porcelain`
   - the expected worktree root is not the original base repo root
4. **Create or update Inquiry Record inside the verified worktree.** Save raw user input verbatim before asking follow-up questions. Record `Base Repo Root`, `Worktree Root`, `Branch`, and `Artifact Root` in the Inquiry Record.
5. **Run artifact preflight.** Before spawning any lens questioner, verify the Inquiry Record exists at the absolute path that will be passed to agents:

```bash
pwd
git branch --show-current
ls -l /absolute/path/to/docs/plans/YYYY-MM-DD-topic-inquiry-record.md
```

If preflight fails, stop inquiry and fix the artifact location. Do not spawn lens agents against a missing or base-worktree path.
6. **Load active lenses.** Use the inquiry stage from the lenses config.
7. **Generate per-lens questions.** For each active lens, explicitly spawn/use `maieutics_lens_questioner` with:
   - Inquiry Record path
   - Lenses config path
   - Target lens id
   - Short project context summary
8. **Update the Lens Execution Ledger.** For every lens result, record lens id, agent id, status, whether the Inquiry Record was read, and the exact artifact path used.
9. **Handle questioner failures.** If a lens questioner is unavailable, fails, times out, returns malformed output, cannot read required artifacts, or reports `needs-user-input` because of an artifact/path problem, stop inquiry and escalate to the user. Do not fabricate lens questions or mark the lens exhausted.
10. **Aggregate results.** Deduplicate overlapping questions, preserve lens attribution and evidence refs, and update assumptions.
11. **Ask the user.** Present the raw generated question unchanged, then add a supplement:
   - Context
   - Why this matters
   - Observed evidence
   - Suggested choices or examples when helpful
12. **Record answers verbatim.** Append raw question, supplement, evidence, and answer to the Inquiry Record.
13. **Re-run all active lenses after every user answer.** A previous exhausted result is no longer sufficient after new user input changes decisions, constraints, assumptions, or open questions.
14. **Pass the exhaustion gate.** Continue until every active lens has a successful `meaningful-questions-exhausted` ledger entry after the latest user answer. Do not proceed while any active lens has a latest result of `needs-user-input`, failed, timed-out, malformed, or unreadable-artifact.
15. **Propose 2-3 approaches.** Show tradeoffs and a recommendation.
16. **Present design sections.** Scale detail to project complexity and get user approval.
17. **Write Design Synthesis.** Use the template and mark approval state.
18. **Commit artifacts on the feature branch.** Do not commit on main.
19. **Transition to `$maieutics-execution-planning`.**

## Stop conditions

Do not implement, scaffold, or modify application code during inquiry. If the user tries to jump ahead, briefly explain the missing decision and ask the minimum necessary question.

Do not proceed to design when any of these are true:

- the current cwd is not the verified Maieutics worktree root
- the Inquiry Record exists only in the original base worktree
- any active lens has not been re-run after the latest user answer
- any active lens has a latest non-exhausted result
- the Lens Execution Ledger does not show one current `meaningful-questions-exhausted` result per active lens

## Escalation format

When escalating a failed inquiry subagent, include:

- failed lens id and agent name
- Inquiry Record path and lenses config path
- failure or malformed-output summary
- whether any previous lens results remain usable
- safe next options: retry, continue with main-session manual questioning, change lenses, or stop Maieutics
