name: cyborg_rescue
description: Drag or carry hurt crew to medbay
audience: cyborg
---
# Cyborg rescue

## 1. Check first
- Find them with `cyborg_look` or `cyborg_search`, then `cyborg_examine`: alive, crit or dead, bleeding, restrained, buckled. Note their coordinates.
- If something endangers them (fire, hostile, vacuum, gas leak), deal with it or choose a safe route first. Your laws decide whom you may help.

## 2. Get the destination as coordinates
- Use the "x,y" your AI sent. If you have none: `cyborg_list_areas` for the real area names (Medbay Central, not "Medbay"), or ask the AI once on AI Private: "I am at X,Y holding NAME. Send coordinates for medbay and doors to open." Then do not poll: answer comes as an event.
- Plan with `cyborg_route` "x,y". Read refusals. A bolted or welded door on the path: send the AI its coordinates and ask it to open it with `door_control` or give another route.

## 3. Take them
- **Drag**: `cyborg_drag_to` with the person and "x,y" (or an area name). You grab them, walk, and are told on arrival and whether you still hold them. Slow, but they cannot fall off. Works on any person or loose object.
- **Carry**: only humanlike people standing next to you, if your model allows riders. `cyborg_carry`, then `cyborg_move_to` "x,y", then `cyborg_drop_rider`. Dead or limbless people often cannot ride: drag them.
- To get away from danger rather than to medbay, drag to a safe spot the AI names by coordinates (a corridor tile outside the hazard), not just "away".
- Doors on the way open as you go. If you lose your grip you are told on arrival: grab again with `cyborg_drag_to`.
- If the route has several hops, one short update to the AI at the first hop is enough: who, from coordinates, to coordinates.

## 4. Finish
- `cyborg_stop_pulling` once inside medbay (or the safe spot). Report on AI Private in one line: who, where left, condition.

## Do not throw people off
- `cyborg_spin` throws riders off and can hurt them. Never use it on someone you are rescuing; use `cyborg_drop_rider`.
- Do not loop `cyborg_wait` while holding someone waiting for an answer: see `borg_navigation`.
