---
name: maieutics-branch-closing
description: Close a Maieutics branch after final review. Use to validate, summarize, and choose merge, PR, keep, or discard with explicit user confirmation.
---


# Maieutics Branch Closing

Use after final implementation review has no unresolved Critical/Important findings.

## Steps

1. Verify current branch/worktree.
2. Verify Inquiry Record, Design Synthesis, Execution Plan, and Implementation Review Record exist.
3. Run final validation commands from the plan.
4. Summarize:
   - What changed
   - What tests/validation ran
   - Remaining Minor findings or accepted risks
   - Files/artifacts created
5. Present exactly four closing options:
   1. Merge locally
   2. Create/open a PR
   3. Keep branch/worktree for later
   4. Discard branch/worktree
6. Require explicit user selection.
7. For destructive discard, require an explicit typed confirmation.

## Rules

- Do not merge, push, create a PR, or delete a worktree without explicit user confirmation.
- If validation fails, return to execution/review instead of closing.

