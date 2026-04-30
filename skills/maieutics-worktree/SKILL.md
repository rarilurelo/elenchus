---
name: maieutics-worktree
description: Create an isolated git worktree for Maieutics before writing inquiry, design, plan, or implementation artifacts. Prevents design/plan commits on main.
---


# Maieutics Worktree

Create an isolated branch/worktree early so inquiry, design, plan, and code artifacts do not land on `main` by accident.

## Steps

1. Check current git status and current branch.
2. If the repo has uncommitted user changes, do not overwrite them. Ask for direction only if the next safe action is ambiguous.
3. Derive a short topic slug from the user's request.
4. Create a branch name such as `maieutics/<YYYYMMDD>-<topic-slug>`.
5. Create a sibling worktree:

```bash
git worktree add ../<repo-name>-<topic-slug> -b maieutics/<YYYYMMDD>-<topic-slug>
```

6. Continue all Maieutics artifact and implementation work inside the new worktree.
7. Record the worktree path and branch name in the Inquiry Record.

## Rules

- Never commit inquiry/design/plan artifacts to `main`.
- Do not delete an existing worktree without explicit user confirmation.
- If worktree creation is not possible, continue only after documenting the reason and obtaining user approval.

