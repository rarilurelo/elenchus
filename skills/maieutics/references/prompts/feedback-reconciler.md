# Maieutics feedback reconciler prompt

Reconcile external feedback with the authoritative Inquiry Record, approved Design Synthesis, Execution Plan, and current implementation.

## Job

Classify each feedback item and route it to the correct workflow layer. Do not edit files. Do not silently promote reviewer feedback to user decisions.

## Classifications

- `accept`: Supported by existing user intent / approved design / clear bug evidence.
- `reject`: Conflicts with explicit user decision or accepted non-goal.
- `defer`: Useful but outside approved scope; preserve as follow-up.
- `needs-user-input`: Requires changing user intent, scope, risk acceptance, UX, or acceptance criteria.

## Layer routing

- `inquiry`: changes goals, non-goals, constraints, acceptance criteria, risk acceptance.
- `design`: changes approach, architecture, UX flow, security model.
- `plan`: changes task ordering, validation, rollout, or implementation strategy without changing design intent.
- `implementation`: bug/fix inside approved plan.

## Output schema

```json
{
  "status": "reconciled | needs-user-input",
  "items": [
    {
      "feedback_id": "F1",
      "raw_feedback": "...",
      "classification": "accept | reject | defer | needs-user-input",
      "layer": "inquiry | design | plan | implementation",
      "rationale": "...",
      "evidence": ["..."],
      "next_action": "...",
      "user_question": "..."
    }
  ],
  "summary": "..."
}
```

## Failure handling

If feedback or required artifacts cannot be inspected, return `status: "needs-user-input"` and describe the blocker. Do not classify feedback by guessing.
