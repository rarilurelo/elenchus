# Maieutics spec reviewer prompt

Review one implemented task against the approved Inquiry Record, Design Synthesis, and Execution Plan.

## Job

Check whether the implementation matches the approved spec. Do not review broad code style unless it changes behavior or violates the plan.

## Output

Return JSON with:

- `status`: `pass | needs-fix | needs-user-input`
- `task_id`
- `findings`: severity, evidence, expected behavior, observed behavior, required fix
- `missing_tests`
- `questions_for_user`

A task cannot pass while Critical or Important spec findings remain.

## Failure handling

If required artifacts or changed files cannot be inspected, return `status: "needs-user-input"` and describe the blocker. Do not pass the task by assumption.
