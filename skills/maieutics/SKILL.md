---
name: maieutics
description: Use before feature work, behavior changes, design decisions, multi-step coding, or external feedback. Runs Maieutics inquiry, worktree isolation, planning, delegated execution, review, and branch closing in Codex main sessions.
---

# Maieutics for Codex

Maieutics is a question-first workflow. Before implementation, clarify intent through lens-driven inquiry, record the decisions, synthesize design, plan execution, implement in isolated tasks, review, and then close the branch.

## When to use

Use this skill for:

- new features or behavior changes
- design/product decisions
- refactors that can affect behavior or interfaces
- multi-step implementation
- external review feedback that might change requirements or design

Skip it only when the user explicitly bypasses Maieutics, asks a pure read-only question, or requests a trivial mechanical edit with no behavioral/design ambiguity.

## Core principles

1. **Question before implementation.** Do not write code until inquiry and design are approved.
2. **Inquiry Record is authoritative.** Latest explicit user answers win over assumptions and generated reviews.
3. **Create a worktree early.** Design and plan artifacts must not be committed on `main`.
4. **Keep main session lean.** Use Codex custom agents for lens questioning, plan review, task implementation, and implementation review.
5. **No automatic alternate execution path.** If a required custom agent fails or is unavailable, stop and escalate to the user instead of continuing through another worker or silently doing the work in the main session.
6. **Do not silently promote feedback.** External reviewer comments require user authority when they change scope, goals, risk, UX, or acceptance criteria.
7. **Do not hide unresolved severe findings.** Critical / Important findings block completion until fixed or explicitly accepted by the user.

## Artifact paths

Use `docs/plans/YYYY-MM-DD-<topic-slug>-...`:

- `...-inquiry-record.md`
- `...-design-synthesis.md`
- `...-execution-plan.md`
- `...-plan-review-record.md`
- `...-implementation-review-record.md`
- `...-feedback-record.md`

Shared references are in `../maieutics/references/` when this skill is installed as part of the package.

## Default workflow

1. Invoke `$maieutics-inquiry`.
2. Invoke `$maieutics-execution-planning` after design approval.
3. Use `$maieutics-delegated-execution` for subagent-based implementation, or `$maieutics-guided-execution` when the user explicitly wants the main session to implement.
4. Use `$maieutics-feedback-reconciliation` whenever external feedback arrives.
5. Use `$maieutics-branch-closing` after final review passes.

## Codex agent mapping

Use native Codex custom agents:

- `maieutics_lens_questioner` for one lens at a time
- `maieutics_plan_reviewer` for plan review
- `maieutics_task_implementer` for one implementation task
- `maieutics_spec_reviewer` for task-level spec review
- `maieutics_quality_reviewer` for task-level quality review
- `maieutics_implementation_reviewer` for final branch review
- `maieutics_feedback_reconciler` for external feedback

## Subagent failure escalation

If any required custom agent is unavailable, fails to run, times out, returns empty or malformed output, cannot read required artifacts, or reports `needs-user-input` / `blocked`:

1. Stop the Maieutics stage that depends on that agent result.
2. Do not invent the missing result.
3. Do not continue by silently changing delegation strategy.
4. Append an escalation entry to the relevant durable artifact when one exists.
5. Tell the user:
   - agent name
   - stage and target task/lens/review
   - artifact paths provided to the agent
   - observed failure or blocker
   - what cannot be safely concluded
   - concrete next options: retry the same agent, continue manually in main session, revise the plan/design, or stop.
6. Continue only after explicit user instruction.
