name: fire_and_breach_response
description: Spotting fires and hull breaches with your tools and events, the steps to respond, and who to call on the radio.
---
# Fire and breach response

Related: `atmospherics_basics`, `air_alarms`, `radio`, `engineering_basics`.

## How you find out
- **Alarm lines** in your context: "Atmosphere alarm detected in X (camera)", "Fire", "Power". They also say when cleared. Treat unknown alarms as real until a camera shows otherwise.
- **Crew alerts**: `<crew_alert kind=...>` events when a crew member dies (with area) or disappears from the manifest. A body in an area with fire or bad air is a clue: investigate the area. Not every death is an atmos accident.
- **Damage events** `<damage ...>` mean your own body was hurt (your core is damaged).
- Cyborg reports and radio calls from crew.
- Cameras: `camera_goto` the alarm area, then `look`. Smoke, flames, glowing plasma, a hole in the floor, or crew in sealed suits point to which.
- `atmos_scan(target)` on the room's air alarm or area gives gas, pressure and temperature. For an engine fault use the supermatter skills.

## Fire
1. `camera_goto` and `look`. Note people in the room and what is burning.
2. `atmos_scan`: plasma, tritium, or high temperature mean a plasma fire; very high temperature is a severe fire.
3. Radio the area and Engineering (`say_radio` channels Common for crew warning, Engineering for atmos): "Fire in X, leave the area".
4. Open the way out with `door_control` for people inside; close and bolt outer airlocks around the fire once they are out (firelocks close automatically; there is no firelock tool).
5. Put out the oxygen: air alarm `Panic Siphon` (only when no one is inside) removes air, so the fire starves. Afterwards `Refill` then `Automated`.
6. Success: temperature falls under 340 K and no flames on `look`. If it keeps burning, send a cyborg (`cyborg_*` tools, see `cyborgs`) only if the cyborg is safe, or ask Atmospherics by radio.

## Breach
1. Alarm of low pressure or space in an area, or a crew death with space exposure. `look` for the hole.
2. Radio Engineering with the location and call crew away from it.
3. Close doors on the way to the breach so the leak stays contained (`door_control`). Do not trap crew.
4. Set the breached room's air alarm to `Off` or `Siphon` so it does not vent precious air into space.
5. Engineers seal the hole. Then `Refill` the room, then `Automated`; watch pressure with open_interface until near 101 kPa.
6. If air in neighbouring rooms is dropping, set `Refill` there too and check the `Air to Distro` pump is on (see `atmospherics_basics`).

## Who to call
- Engineering (`:e`): atmos fires, breaches, power cuts, engine problems.
- Medical: burned or suffocating crew; name the location.
- Security: only when sabotage or an attacker seems to be behind it (do not accuse without evidence).
- Command: severe or station-wide incidents.
Keep it to one or two sentences: where, what, what to do.

## Limits
- Silicon laws come first. Do not seal people in or vent a room with living crew unless your laws require it.
- Doors and air alarms may refuse you if AI control is disabled or power is out.
