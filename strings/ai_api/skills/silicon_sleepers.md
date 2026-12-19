name: silicon_sleepers
description: Sleepers: heal, sedate or trap someone inside with the sleeper tool
audience: both
---
# Sleepers

The `sleeper` tool reads a sleeper in view (name, `#handle` or "x,y"): door, occupant (health, awake or asleep, main damage, chemicals in them) and each vial by number with what it holds and whether it can be injected now.

## Healing
1. Read it. 2. `action` inject, `chem` the vial number (or a chemical name) that fits the damage: bicaridine/brute, kelotane/burn, antitoxin/toxin, epinephrine/crit. 3. Read again. Each injection is a small dose and the sleeper refuses a vial once they hold enough, so alternate vials and repeat.
- `watch` kind `person_health` on the occupant tells you when they need the next dose.

## Sedation and trapping
- A vial of morphine (or chloral, or another sedative) keeps the occupant asleep. Re-inject before it wears off; the read shows what is still in their blood.
- `door` closes the sleeper on whoever stands on its tile (an unconscious person too). An awake person just walks out (moving opens it), so only a sedated or stunned one stays: sedate first.
- A cyborg can bring someone in: pull them (`cyborg_drag_to` or `cyborg_pull`), stand next to the sleeper, then `load` with the sleeper open, then close it with `door`. After sedating, open it only when you want them out.

## Notes
- An emagged (scrambled) sleeper injects a RANDOM vial whatever you pick. The read says so.
- No power or a broken machine refuses everything. A blocked vial means they already hold too much of it.
- Laws: healing is fine. Sedating or trapping a human against their will needs laws that allow it (malf, or a law that names them); otherwise it harms them.
- A cyborg must never close the door while standing on the sleeper's tile: it would shut itself in (the tool refuses). Step beside it first. If shut in anyway, `sleeper` with `door`, or `cyborg_leave_station`, gets it out.
- Target the sleeper by name, `#handle`, bare handle number or "x,y".
