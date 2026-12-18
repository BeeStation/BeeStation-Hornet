name: working_with_task_lists
description: Keeping a task_list for multi-step jobs
audience: both
---
# Working with task lists

The `task_list` tool is your checklist. It is shown to you with every turn and is not part of the history, so compaction never erases it.

## When to make a list
- Any job with more than 3 steps: starting or repairing an engine, a multi-part repair, a rescue, a long errand for a cyborg.
- Make it BEFORE the first action. Use `set` with every step in order. Put coordinates and exact names in the items.
- If you learn of a missed step, `add` it at once.

## Keeping it
- Exactly one item `in_progress` at a time. Mark the next one when you start it.
- Mark `done` only after you verified the result (looked, scanned or read a monitor), not after you only sent the command.
- If a step fails, leave it `in_progress` or add a fix step. Do not mark it done.
- After compaction or a long pause, read the list first (`view`), then continue with the `in_progress` item.
- When the whole job is verified, `clear` the list, or `set` the next job.

## Writing items
- Short and specific: "Open pump at 142,88 to 4500 kPa", not "fix gas".
- One action per item. Split anything with "and".
- Keep it under about 12 items; merge trivial steps.
