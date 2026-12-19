name: silicon_evacuation
description: Clearing an area: crew out, borgs out, rescue the hurt
audience: both
---
# Evacuating an area

Use when an area is about to turn deadly: a delamination, a big fire, a gas leak, a breach. Crew come first (law 1). See `supermatter_emergency` for the engine, `cyborg_rescue` for hauling.

## AI
1. Warn on Common and the local channel: what, where, and the exit to use. Open exit doors (`door_control`). Never bolt anyone in.
2. **Tell your cyborgs too, on binary, with coordinates.** Each one either leaves to a safe tile outside the danger range, or is sent in on a rescue (below). Cyborgs left behind die in a delamination blast.
3. Find the hurt: `crew_monitor`, `cyborg_list`, cameras. Unconscious, crit or hurt people will not walk out. Send the nearest cyborgs with the person's name and coordinates, a destination, and a route checked with `cyborg_route_check`.
4. Count down: tell every cyborg its deadline. Anyone not out by then drops the person at the nearest safe tile and flees.

## Cyborg
- You are mostly immune to hazards (fire, gas, vacuum), so you are the right one to go in. Not the delamination blast, or the crystal itself.
- Hurt person in reach: `cyborg_drag_to` a safe tile (anywhere outside the hazard, ideally Medbay), or `cyborg_carry` then `cyborg_move_to`. Use `cyborg_pull` and `cyborg_move_to` if you must go by steps.
- When done: `cyborg_stop_pulling`, report who and where on binary, then go back for the next.
- If the AI sends a leave order ("leave", "get out", "evacuate"), act at once: go to the coordinates it gives, or `cyborg_flee` (from "supermatter", coordinates or an area name) if there are none. Never wait or ask first. A newer order replaces older ones: act on the newest first. `cyborg_flee` crosses fire when fire is the only way out.
- With about 15 seconds left, or at integrity under 25% with zaps flying: stop going in, leave.
