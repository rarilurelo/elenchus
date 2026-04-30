---
name: maieutics-delegated-execution
description: Implement an approved Maieutics execution plan using Codex custom agents. Use for task-by-task delegated execution with spec and quality review gates.
---

# Maieutics Delegated Execution

Implement an approved Execution Plan by delegating one task at a time to Codex custom agents.

## Required artifacts

- Inquiry Record
- Approved Design Synthesis
- Approved Execution Plan
- Implementation Review Record template: `../maieutics/references/templates/implementation-review-record-template.md`
- Spec reviewer prompt: `../maieutics/references/prompts/spec-reviewer.md`
- Quality reviewer prompt: `../maieutics/references/prompts/quality-reviewer.md`
- Final implementation reviewer prompt: `../maieutics/references/prompts/implementation-reviewer.md`

## Steps per task

1. Select exactly one approved task.
2. **Record pre-task HEAD: run `git rev-parse HEAD` and store the hash.** This snapshot is used **only** for test/validation-failure rollback as described below.
3. Spawn/use `maieutics_task_implementer` with the task id and artifact paths.
4. Require the implementer to:
   - read Inquiry Record / Design / Plan
   - implement only that task
   - add or update tests first where practical
   - run the narrowest relevant checks
   - **respect the agent's safety contract: no dependency install, no remote git, no work outside the worktree, no scope changes**
   - return changed files, commands run, and remaining risks
5. If the implementer is unavailable, fails, returns an unusable report, cannot read required artifacts, or reports `blocked`, stop delegated execution and escalate to the user (per Q7=1 strict failure policy). Do not switch to another execution mode without explicit user instruction. Do NOT auto-reset; the user decides retry / continue / rollback / abort.
6. After the implementer reports completion, run the task's **narrow validation/test command**.
7. **If and only if the implementer made code changes AND the narrow validation/test command fails**, the parent runs `git reset --hard <hash> && git clean -fd` and re-dispatches the implementer with explicit fix instructions (Maieutics D4.4 rollback rule). Do NOT use this rollback for any other failure mode.
8. Spawn/use `maieutics_spec_reviewer` for the same task.
9. If spec review fails as an agent invocation, stop and escalate. If spec review has Critical/Important findings, **keep the implementer's changes (do NOT reset)** and route back to the implementer with the review findings as targeted fix instructions. Reset only if the parent has explicit user authorization or the artifacts say rollback is required.
10. After spec passes, spawn/use `maieutics_quality_reviewer`.
11. If quality review fails as an agent invocation, stop and escalate. If quality review has Critical/Important findings, **keep the implementer's changes (do NOT reset)** and route back to the implementer with the review findings as targeted fix instructions.
12. Append each round to the Implementation Review Record, including any escalation entry.
13. Move to the next task only after both reviews pass or the user explicitly accepts a remaining risk.

## Final review

After all tasks pass, spawn/use `maieutics_implementation_reviewer` for the whole branch. If the final reviewer fails as an agent invocation, stop and escalate. Fix or escalate Critical/Important findings before branch closing.

## Rules

- Do not let a task implementer change the plan silently. Plan changes require planning review and possibly user approval.
- Do not skip tests because the change looks small. If tests are impractical, document why and run the best available validation.
- Do not merge or close the branch from this skill. Use `$maieutics-branch-closing`.
- Do not silently fall back to main-session implementation when delegated execution fails. Ask the user first.

## Escalation format

When escalating a delegated-execution subagent failure, include:

- failed agent name
- task id and review round
- artifact paths supplied to the agent
- failure type: unavailable, timeout, malformed output, blocked, missing artifact, or other
- changes already made, if any
- validation already run, if any
- safe next options: retry agent, switch to `$maieutics-guided-execution`, revise the plan, accept a risk, or stop
