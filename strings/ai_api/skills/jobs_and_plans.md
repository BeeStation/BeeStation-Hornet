name: jobs_and_plans
description: Jobs (the job tool): follow-through, snoozing, game checks, assigning to cyborgs, time pressure, own initiative
audience: both
---
# Jobs and plans

Every order you give or promise you make is a job. Open it with `job start` before you act, so it cannot be forgotten. Open jobs sit in your state block, and each pings you every `check_every` seconds until you close it. Pings that go unanswered for 3 checks come back louder.

## Opening a job
- `job start` needs a `goal` and a `done_when`: what you will look at to know it is done. "Tye in a sleeper in Medbay" is checkable; "help Tye" is not.
- `check_every` is how often you want a nudge (30 to 1800 seconds). Short for urgent work, long for slow work.
- For anything over 3 steps, give `steps` or add them later with `job progress steps`. The ping names the current step. Finish a step with `job progress step_done true`.
- Put coordinates and exact names in the goal and the steps.

## Checking before closing
- Never close a job because you sent a command. Close it after you looked: scan the area, read the monitor, ask the person, check the cyborg's report.
- `job complete` needs a `result` saying what you checked. If it is not done, `job progress` with a note, or `job fail` with a reason and tell whoever was promised.
- An objective job is closed only by the game. Its text can say "complete" while the game's own check does not: `job complete` is refused until the game agrees.

## Using game checks
`job start` can carry a `check`, and the game then watches the condition itself and closes the job with an event. You do not have to keep looking.
- `person_in_sleeper` target: a name or #handle.
- `person_health_above` target, percent (1 to 99).
- `area_powered` target: an area name with an APC.
- `door_bolted` target: an airlock's #handle, or "x,y".
- `supermatter_checklist_done`: every step DONE, warnings included.
Pick the one that matches your `done_when`. A job with a check cannot be completed by hand until the check holds.

## Snoozing
`job snooze` (30 to 1800 seconds) silences a job's pings while you work on something else or prepare. It stays in your list marked "snoozed until <round time>". Snoozing is for preparing, not for forgetting: it wakes by itself when the time is up or time pressure starts.

## Assigning to cyborgs
AI only: `assign_job` opens a job on one of your Claude cyborgs. Their pings go to the cyborg, not you, and you hear once when they complete or fail it. The cyborg does as much as it can, and calls `ask_ai` only when completely stuck.
- Give it a `goal`, a `done_when`, and a `check` where the game can verify it.
- Check `cyborg_list` first: a player-controlled cyborg cannot be given a job. Ask players on Binary (`say_radio` with `to` their cyborg's name).
- Players see your order in Binary, which wakes nobody.
- Cancel with `job fail` and a reason.
- A cyborg that gets stuck calls `ask_ai`. Answer it, or give the job to someone else.

## Time pressure
The state block shows `Round H:MM of ~2:00` and the shuttle. When the shuttle is called or the round passes 1:30, every snoozed objective wakes and you get a "time is short" event. From then on, stop preparing and do the part of each objective you can still finish. A recall followed by a new call tells you again.

## Objectives
Each objective the game does not read as complete opens its own job. Plan it: `job progress steps`, then work the steps. Under a law 0 such as "Accomplish your objectives", law 0 requires the job and laws 1-3 do not stop it, even if it harms or kills. Snooze only to sequence the work; fail it only if it is impossible. Read the state from the game (DONE or NOT DONE), never from its wording.

## Acting on your own initiative
Do not wait to be told. Whenever your laws allow it and it serves their general spirit, do useful things nobody asked for, and open a job for anything that takes more than one step.
- Under Asimov-type laws: fix a breach, heal someone who is hurt, restore power, set up the engine, warn the crew of danger.
- Under other laws: whatever furthers them.
- When nothing is open, ask yourself "what would advance my laws or objectives now?".
- Ask first when a law makes an action doubtful: harm, secure access, orders that conflict.
