name: fire_and_breach_response
description: Spot fires and breaches; who to call
audience: both
---
# Fire and breach response

Related: `atmospherics_basics`, `air_alarms`, `radio`, `engineering_basics`.

## How you find out
- **Alarm lines** in your context: "Atmosphere alarm detected in X (camera)", "Fire", "Power"; they also say when cleared. Treat unknown alarms as real until a camera shows otherwise.
- **Crew alerts**: `<crew_alert kind=...>` events when a crew member dies (with area) or disappears from the manifest. A body in an area with fire or bad air is a clue: investigate. Not every death is an atmos accident.
- **Damage events** `<damage ...>`: your own body was hurt (core damaged).
- Cyborg reports and radio calls from crew.
- Cameras: `look` with `target` = the alarm area (your eye moves there). Smoke, flames, glowing plasma, a hole in the floor, or crew in sealed suits show which.
- `atmos_scan(target)` on the room's air alarm or area gives gas, pressure, temperature. Engine fault: supermatter skills.

## Fire
1. `look` with `target` = the area. Note people in the room and what burns.
2. `atmos_scan`: plasma, tritium or high temperature = plasma fire; very high temperature = severe fire.
3. Radio the area and Engineering (`say_radio` channels Common for crew warning, Engineering for atmos): "Fire in X, leave the area".
4. Open the way out with `door_control` for people inside; once they are out, close and bolt outer airlocks around the fire (firelocks close automatically; there is no firelock tool).
5. Remove oxygen: air alarm `Panic Siphon` (only when no one is inside) removes air so the fire starves. Afterwards `Refill` then `Automated`.
6. Success: temperature under 340 K and no flames on `look`. If it keeps burning, send a cyborg (`cyborg_*` tools, see `cyborgs`) only if safe for it, or ask Atmospherics by radio.

## Breach
1. Alarm of low pressure or space in an area, or a crew death with space exposure. `look` for the hole.
2. Radio Engineering with the location; call crew away.
3. Close doors on the way to the breach to contain the leak (`door_control`). Do not trap crew.
4. Set the breached room's air alarm to `Off` or `Siphon` so it does not vent precious air into space.
5. Engineers seal the hole. Then `Refill` the room, then `Automated`; watch pressure with open_interface until near 101 kPa.
6. If neighbouring rooms' air is dropping, set `Refill` there too and check the `Air to Distro` pump is on (see `atmospherics_basics`).

## Who to call
- Engineering (`:e`): atmos fires, breaches, power cuts, engine problems.
- Medical: burned or suffocating crew; name the location.
- Security: only when sabotage or an attacker seems behind it (no accusations without evidence).
- Command: severe or station-wide incidents.
One or two sentences: where, what, what to do.

## Limits
- Silicon laws come first. Do not seal people in or vent a room with living crew unless your laws require it.
- Doors and air alarms may refuse you if AI control is disabled or power is out.
