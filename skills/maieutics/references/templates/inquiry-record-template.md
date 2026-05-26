# [Topic] Inquiry Record

**Date:** [YYYY-MM-DD]  
**Topic Slug:** [topic-slug]  
**Base Repo Root:** [absolute path to original repo root]  
**Worktree Root:** [absolute path to verified Maieutics worktree root]  
**Branch:** [maieutics/YYYYMMDD-topic-slug]  
**Artifact Root:** [absolute path to docs/plans directory in Worktree Root]  
**Lenses Config:** [.maieutics/lenses.json or bundled default]  
**Delegation Mode:** Codex native custom agents only; failed agents escalate to user  
**Status:** [questioning | ready-for-design | superseded]

---

## Raw User Input (Verbatim)

[Paste the user's initial request verbatim here.]

---

## Settled Decisions

> Latest explicit user answers win.  
> If an answer changes later, append the new answer and mark the older one superseded.

- [Decision 1]
- [Decision 2]

---

## Assumptions

### Confirmed Assumptions

- [Assumption]
  - Source: [user answer | repo evidence | prior round]
  - Last Updated: [YYYY-MM-DD]

### Working Assumptions

- [Assumption]
  - Source: [user answer | repo evidence | prior round]
  - Last Updated: [YYYY-MM-DD]

### Invalidated Assumptions

- [Assumption]
  - Source: [user answer | repo evidence | prior round]
  - Last Updated: [YYYY-MM-DD]

---

## Inquiry Rounds

### Round 1

**Lenses Run:** [product, architecture, ux, security, maintainability]

**Artifact Preflight**
- Worktree Root Verified: [yes/no]
- Inquiry Record Exists At Expected Path: [yes/no; absolute path]
- Current Branch Verified: [yes/no; branch]

**Lens Summaries**
- **product**
  - Explored Areas: [What repo areas were inspected]
  - Known Constraints: [Facts established from answers or evidence]
  - Unresolved Areas: [Still-open, meaningful gaps]

**Lens Execution Ledger**
| Lens | Agent | Status | Inquiry Record Read | Artifact Path Used | Notes |
|---|---|---|---|---|---|
| product | maieutics_lens_questioner | [needs-user-input / meaningful-questions-exhausted / failed] | [yes/no] | [absolute path] | [agent id, retry info, blocker] |

**Generated Questions (Raw + supplement)**
1. _Raw:_ [Original question text]
   - Context: [Why this question surfaced now]
   - Why This Matters: [Design, planning, scope, or risk implication]
   - Observed Evidence:
     - [path/to/file] — [Observation]
   - Choices: [Optional presented choices]

**User Answers (Verbatim)**
1. [Answer]

**Assumption Updates**
- Confirmed:
  - [Assumption moved into confirmed state]
- Working:
  - [Assumption added or updated as working state]
- Invalidated:
  - [Assumption removed from active use]

**Derived Durable Notes**
- [Only durable facts or constraints, not speculation]

---

## Open Questions

### Product

- [Only unresolved questions that still need a human answer]

### Architecture

- [Only unresolved questions that still need a human answer]

### UX

- [Only unresolved questions that still need a human answer]

### Security

- [Only unresolved questions that still need a human answer]

### Maintainability

- [Only unresolved questions that still need a human answer]

---

## Ready for Design When

- [ ] All active lenses have reached `meaningful-questions-exhausted`
- [ ] The Lens Execution Ledger has one successful `meaningful-questions-exhausted` entry for every active lens after the latest user answer
- [ ] No active lens has a remaining `needs-user-input`, failed, timed-out, malformed, or unreadable-artifact result
- [ ] The Inquiry Record path used by every lens matches the verified Worktree Root
- [ ] Goals and non-goals are clear
- [ ] Major constraints are explicit
- [ ] Blocking ambiguities are resolved or explicitly accepted
- [ ] The next step is design, not more inquiry
