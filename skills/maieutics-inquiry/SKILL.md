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
3. **Create or update Inquiry Record.** Save raw user input verbatim before asking follow-up questions.
4. **Load active lenses.** Use the inquiry stage from the lenses config.
5. **Generate per-lens questions.** For each active lens, explicitly spawn/use `maieutics_lens_questioner` with:
   - Inquiry Record path
   - Lenses config path
   - Target lens id
   - Short project context summary
6. **Handle questioner failures.** If a lens questioner is unavailable, fails, returns malformed output, or cannot read required artifacts, stop inquiry and escalate to the user. Do not fabricate lens questions or mark the lens exhausted.
7. **Aggregate results.** Deduplicate overlapping questions, preserve lens attribution and evidence refs, and update assumptions.
8. **Ask the user.** Present the raw generated question unchanged, then add a supplement:
   - Context
   - Why this matters
   - Observed evidence
   - Suggested choices or examples when helpful
9. **Record answers verbatim.** Append raw question, supplement, evidence, and answer to the Inquiry Record.
10. **Repeat.** Continue until every active lens returns `meaningful-questions-exhausted` or only explicitly accepted assumptions remain.
11. **Propose 2-3 approaches.** Show tradeoffs and a recommendation.
12. **Present design sections.** Scale detail to project complexity and get user approval.
13. **Write Design Synthesis.** Use the template and mark approval state.
14. **Commit artifacts on the feature branch.** Do not commit on main.
15. **Transition to `$maieutics-execution-planning`.**

## Stop conditions

Do not implement, scaffold, or modify application code during inquiry. If the user tries to jump ahead, briefly explain the missing decision and ask the minimum necessary question.

## Escalation format

When escalating a failed inquiry subagent, include:

- failed lens id and agent name
- Inquiry Record path and lenses config path
- failure or malformed-output summary
- whether any previous lens results remain usable
- safe next options: retry, continue with main-session manual questioning, change lenses, or stop Maieutics
