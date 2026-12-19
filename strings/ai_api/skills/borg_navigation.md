name: borg_navigation
description: Moving reliably: coordinates, routes, doors, failed moves
audience: cyborg
---
# Borg navigation

## Where to go
- Use coordinates from your AI: `cyborg_move_to` "x,y" (e.g. "122,88"), the most reliable destination. `cyborg_route` and `cyborg_drag_to` take the same.
- Other valid destinations: name of something you can see, an area name, "ai_eye" (where your AI's eye is).
- Unsure of an area name? `cyborg_list_areas` lists real names and locations; use exactly what it prints. Guessing "Medbay" fails; the real name may be "Medbay Central".
- No coordinates and no valid name: ask your AI once on binary with where you are (coordinates from `cyborg_status`) and what you need. Then do other useful work or wait for its event.

## Before a long trip
- `cyborg_route` with the destination: gives distance, areas passed, closed doors and whether you can open them.
- The AI satellite is usually reached by transit tube; if no route, look for a tube station. `cyborg_list_transit` lists stations and where a ride from each ends. A route rides a tube by itself when it cannot walk.
- Space: you can only enter space tiles next to a wall, lattice or catwalk, unless you have ion thrusters (robotics upgrade; the walk switches them on). Space routes cost more, so inside is preferred.
- No full route is not the end: `cyborg_move_to` walks to the closest reachable tile and says what blocks the rest ("Blocked by: ..."). Act on it: ask your AI to open the door, get thrusters, or take the tube. `cyborg_route` shows the same plan.
- A refusal says why (no path, bolted, welded, no power, no access) and what to do. Act on that; do not retry the same call.

## Doors
- Doors and firelocks on your path open as you go. `cyborg_door_control` for one you must open yourself.
- A bolted or welded door cannot be opened by you. Tell the AI the door's coordinates and ask it to open it with `door_control`, or ask for another route. Example: `Door at 140,120 is bolted. I am at 130,120 heading to 122,88. Open it or give another route.`

## Moving
- A move returns at once; you are told when you arrive or fail. Do not poll with `cyborg_wait` or `cyborg_status`: do something useful or end your turn and the event will wake you.
- A new task or `cyborg_stop` cancels the current move. Stop only if the path is truly wrong.
- Moving while pulling someone drags them: see `cyborg_rescue`.
- Long trips are walked in hops: arrival at a waypoint is not the end. Wait for "arrived at the destination".
- A hop failing twice at the same spot: report the blocker's coordinates to the AI instead of a third try.
- A route crosses fire only when there is no other way, and says "Crosses fire at x,y". Burning is better than staying near a danger.
- To get away from something: `cyborg_flee` with `from` ("supermatter", "x,y", a handle, a visible thing or an area name) and optional `distance`. It picks the nearest safe tile that far away, preferring another area. Do not escape with `cyborg_move_to` an area name: that goes to the area's nearest tile, maybe right beside the danger.
- A newer AI order replaces older ones: act on the newest first. `cyborg_wait` is refused while unread events are queued: end your turn to read them. On "leave", "get out" or "evacuate", flee at once; never wait or ask first.

See `efficient_tool_use`.
- Stuck at a tile you cannot enter (plastic flaps stop robots)? `cyborg_mark_blocked` it ("x,y", a direction or #handle), then `cyborg_move_to` again for a route around. Shut inside a sleeper, locker or crate: `cyborg_resist`.
