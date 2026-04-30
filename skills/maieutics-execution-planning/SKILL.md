---
name: maieutics-execution-planning
description: Create and review a Maieutics execution plan after the user approves design. Use before coding approved designs.
---

# Maieutics Execution Planning

Create an implementation plan from the approved Inquiry Record and Design Synthesis.

## Required artifacts

- Inquiry Record
- Approved Design Synthesis
- Execution Plan template: `../maieutics/references/templates/execution-plan-template.md`
- Plan Review template: `../maieutics/references/templates/plan-review-record-template.md`
- Plan reviewer prompt: `../maieutics/references/prompts/plan-reviewer.md`

## Steps

1. Verify the Design Synthesis is approved by the user.
2. Read the Inquiry Record and Design Synthesis. Latest user answers in the Inquiry Record win.
3. Draft an Execution Plan with small, independently reviewable tasks.
4. Every task must include:
   - Goal
   - Scope in/out
   - Files likely touched
   - Test-first or test-pinning expectation
   - Done criteria
   - Narrow validation command
5. Explicitly spawn/use `maieutics_plan_reviewer` to review the plan.
6. If the plan reviewer is unavailable, fails, returns malformed output, cannot read required artifacts, or reports `needs-user-input`, stop planning and escalate to the user. Do not approve the plan without review.
7. Record review results in a Plan Review Record.
8. Fix Critical and Important findings.
9. Repeat review until no Critical or Important findings remain.
10. If user authority is required, ask the user and record the answer in the Inquiry Record before updating the plan.
11. Ask for user approval before execution.

## Review-loop rule

Do not stop merely because a fixed round limit was reached. After three failed self-fix rounds, summarize the remaining Critical/Important findings and ask the user how to proceed. Do not mark the plan approved while they remain unresolved.

## Escalation format

When escalating a failed planning subagent, include:

- agent name and attempted review round
- Inquiry Record, Design Synthesis, Execution Plan, and Plan Review Record paths
- failure or blocker
- what cannot be safely concluded about the plan
- safe next options: retry reviewer, revise plan, continue with main-session manual review, or stop
