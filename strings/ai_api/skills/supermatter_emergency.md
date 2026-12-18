name: supermatter_emergency
description: Emergency flow for a supermatter near delamination: find the cause, cool or depower it, call engineers, warn and evacuate, and the aftermath. Read when the crystal speaks or integrity falls.
---
# Supermatter emergency

Thresholds and causes: `supermatter_basics`. Readings: `supermatter_monitoring`. Your laws come first: this flow assumes you want the crew and the station to survive. A malfunctioning AI follows its objectives instead (see `malfunction`). Never bolt people into the engine area.

## What you can and cannot do yourself
- You CAN, through `open_interface` and `interface_action` on machines your eye sees: pumps (`power`, `pressure`), volume pumps (`power`, `rate`), filters (`power`, `rate`, `toggle_filter`), mixers, and **freezers** (`power`, `target`). See `atmospherics_basics` for the parameters.
- You CAN use `door_control` on airlocks, `say_radio`, `announce`, `call_shuttle` and your cyborgs.
- You CANNOT with the tools you have: switch **emitters** (they have no interface; someone must click them), flip **digital valves** (Cooling Loop, Cooling Bypass, Supplemental Cooling, Thermomachine Bypass), open or close **canister valves**, press the **radiation shutter buttons**, or press the Cardinal ejection button. Ask an engineer or a cyborg with `cyborg_move_to`, `cyborg_select_tool`, `cyborg_use_tool_on`. Whether a cyborg can click an emitter or valve with an empty hand is not confirmed, so ask crew first.

## Flow
1. **Confirm.** `supermatter_status` now, and again in a minute. Note integrity, power, temperature, moles and gases. If a countdown is running, jump to step 7.
2. **Call for hands at once** (do this in parallel with step 3): `say_radio` on `Engineering` with the numbers and the cause, for example "Supermatter integrity 62%, gas 540 K, limit 450 K. Turn the freezers on and shut the emitters." Also tell `Command` when below 40%. Send an engineering cyborg to `Supermatter Engine` (`cyborg_move_to`).
3. **Find the cause** and fix it:
 - **Too hot** (temperature above the limit): turn on every freezer and set its `target` to its minimum (open_interface shows `min`). Turn on `Gas to Filter`, then `Atmos to Loop` and `External Gas to Loop` pumps so cold nitrogen flows in (set `pressure` up to a few hundred kPa, not straight to maximum). Ask for **Supplemental Cooling Valve** to be opened and **Cooling Bypass Valve** closed where the map has them. Check with `atmos_scan` on the chamber sensor and `pipe_trace` that gas really moves.
 - **Too much power** (above 5000): get every emitter switched off (ask engineers). Stop anything adding CO2, plasma or tritium. Cold nitrogen lowers heat power; CO2 stops decay and must be removed.
 - **Too many moles** (near 1800 absorbed, "Critical coolant mass reached"): stop the inflow (turn off `External Gas to Loop` and `Atmos to Loop` pumps), raise `Gas to Filter` pressure to draw gas out, engineers can open a waste valve if the map has one (`Waste Release` on Delta and Echo; what it vents is not verified: use `pipe_trace`). Do not just add more cooling gas.
 - **Breach** (integrity falling with space next to the crystal): find it with `look` on cameras around the chamber, send borgs with a welder or RCD, and tell engineers.
 - **Something hitting it** (shots, thrown objects): tell Security with the location.
4. **Re-check after each change** (about 30 seconds). Success is integrity stopping or rising, temperature falling below the limit. If it keeps falling, escalate, do not repeat the same step.
5. **Warn** when integrity is 40% or lower and still falling, or the crystal says "DELAMINATION IMMINENT": `say_radio` on `Common`: "Supermatter delamination possible. Leave Engineering and the engine area now." Use `announce` once if the crew is not already leaving. Open exit doors in the area with `door_control`.
6. **Evacuate** by distance. Everyone within 20 tiles is irradiated, and a long-running oxygen or plasma engine has heavy damage out to about 37 tiles. After 45 minutes of operation treat 40 tiles as unsafe; a young nitrogen-cooled engine is much smaller. Tell crew to leave by the nearest exit, away from the chamber and away from space. Do not send cyborgs inside the final 15 seconds.
7. **If a countdown starts** (damage over 100): you have 15 seconds (5 with a stolen sliver). If integrity recovers above 0 it stops, so keep cooling in case it helps; otherwise get yourself ready for the aftermath (step 8). Only on Cardinal can an engineer eject the crystal (button `supermatter ejection sequence`, Chief Engineer access): ask for it on `:e` and `:c`.
8. **Call the shuttle** with `call_shuttle` if a tesla or singularity delamination looks certain, a lot of damage is expected, or the engineers are dead or absent and it cannot be recovered. Give a clear reason.
9. **Aftermath.** A tesla ball or singularity may escape; anomalies appear around the room. Keep crew away, tell Security and Command, check power with `power_management`, and ask engineers for backup power (solars, SMES). Save a lesson with `memory`: what the cause was and what worked.

## Do not
- Do not turn pumps to maximum pressure blindly: too much gas also causes a singularity delamination.
- Do not send crew or cyborgs into the chamber while zaps are happening (power over 5000), or when integrity is below 25%.
- Do not announce a false alarm: check the reading first.
