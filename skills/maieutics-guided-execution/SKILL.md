---
name: maieutics-guided-execution
description: Implement an approved Maieutics plan in the Codex main session while preserving Maieutics review gates. Use when the user asks not to delegate coding to subagents.
---

# Maieutics Guided Execution

Use this when the user explicitly wants the Codex main session to implement instead of using a task implementer subagent.

## Steps

1. Verify the Inquiry Record, Design Synthesis, and Execution Plan are approved.
2. Pick one task at a time.
3. Implement only that task in the main session.
4. Run the task's tests/validation.
5. Still use `maieutics_spec_reviewer` and `maieutics_quality_reviewer` as independent read-only reviewers.
6. If either reviewer is unavailable, fails, returns malformed output, cannot read required artifacts, or reports `needs-user-input`, stop and escalate to the user. Do not self-approve the task.
7. Fix Critical/Important findings before moving on.
8. Record every round in the Implementation Review Record.
9. Use `maieutics_implementation_reviewer` for final branch review, with the same failure-escalation rule.

## Rules

- Main-session implementation does not bypass review gates.
- Scope changes still require Inquiry Record / Design / Plan updates and user approval.
- Guided execution is chosen only by explicit user instruction, not automatically after delegated execution fails.
