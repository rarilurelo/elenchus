---
name: maieutics-feedback-reconciliation
description: Reconcile external feedback, review comments, bug reports, or real-world test results with Maieutics inquiry/design/plan/implementation artifacts.
---

# Maieutics Feedback Reconciliation

Use this when feedback arrives after design, planning, implementation, PR review, manual testing, or external stakeholder review.

## Required artifacts

- Feedback Record template: `../maieutics/references/templates/feedback-record-template.md`
- Feedback reconciler prompt: `../maieutics/references/prompts/feedback-reconciler.md`
- Existing Inquiry Record / Design / Plan / Implementation Review Record when available

## Steps

1. Capture raw feedback verbatim in a Feedback Record.
2. Identify related artifacts and branch/PR/test context.
3. Spawn/use `maieutics_feedback_reconciler` with feedback and artifact paths.
4. If the feedback reconciler is unavailable, fails, returns malformed output, cannot read required artifacts, or reports `needs-user-input`, stop reconciliation and escalate to the user. Do not classify feedback by guessing.
5. Classify each item:
   - `accept`
   - `reject`
   - `defer`
   - `needs-user-input`
6. Route each accepted item to the correct layer:
   - `inquiry` for goals, constraints, acceptance criteria, or risk acceptance
   - `design` for architecture, UX flow, security model, or approach
   - `plan` for task structure, validation, rollout, or sequencing
   - `implementation` for bugs inside approved scope
7. Ask user questions for all `needs-user-input` items.
8. Promote only explicit user decisions into the Inquiry Record.
9. Invoke the next correct skill:
   - `$maieutics-inquiry` if user intent changes
   - `$maieutics-execution-planning` if plan changes
   - `$maieutics-delegated-execution` or `$maieutics-guided-execution` if only implementation fixes remain

## Rules

- External feedback is not automatically authoritative.
- Do not reject feedback just because it is inconvenient; reject only with evidence from approved artifacts or explicit user decisions.
- Do not implement reconciliation changes until classification and authority are clear.
