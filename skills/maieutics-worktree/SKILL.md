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
5. Create a sibling worktree and capture the expected absolute path:

```bash
git worktree add ../<repo-name>-<topic-slug> -b maieutics/<YYYYMMDD>-<topic-slug>
```

6. Immediately enter and verify the new worktree before writing any durable artifact:

```bash
cd ../<repo-name>-<topic-slug>
pwd
git branch --show-current
git rev-parse --show-toplevel
git worktree list --porcelain
```

7. Treat the worktree as verified only when all of the following are true:
   - `pwd` matches the expected worktree path.
   - `git rev-parse --show-toplevel` matches the same path.
   - `git branch --show-current` matches the new Maieutics branch.
   - `git worktree list --porcelain` lists the expected worktree path and branch.
8. Continue all Maieutics artifact and implementation work inside the verified worktree. Build artifact paths from the verified absolute worktree root, not from the original session cwd.
9. Record the worktree root, branch name, base repo root, and artifact root in the Inquiry Record before starting lens questioning.

## Rules

- Never commit inquiry/design/plan artifacts to `main`.
- Do not delete an existing worktree without explicit user confirmation.
- If worktree creation is not possible, continue only after documenting the reason and obtaining user approval.
- If the worktree verification gate fails, stop the stage. Do not create, move, or commit Maieutics artifacts until the user approves a recovery path.
