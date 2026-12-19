name: supermatter_emergency
description: Near-delamination response: cool, evacuate, aftermath
audience: both
---
# Supermatter emergency

Thresholds and causes: `supermatter_basics`. Readings: `supermatter_monitoring`. Laws come first: this flow assumes you want crew and station to survive. A malfunctioning AI follows its objectives instead (see `malfunction`). Never bolt people into the engine area.

## What you can and cannot do yourself
- CAN: `interface_set_power` (pumps, filters, freezers), `interface_action` (pump `pressure`, freezer `target`, air alarm vents and scrubbers), `ai_click` (emitters, digital valves, radiation shutter buttons, the Cardinal ejection button if you have access), `door_control`, `say_radio`, `announce`, `call_shuttle`, your cyborgs.
- CANNOT: wrench canisters or work manual valves: ask an engineer or send a cyborg with `cyborg_move_to`. No canister valve needed: a wrenched canister feeds the pipes itself; its valve only vents to room air.
- Machines act only when your eye or a cyborg sees them: name by `#handle` or "x,y"; your eye moves there itself if a camera covers it. Power switches toggle: read the state, change once, read again.

## Flow
1. **Run `supermatter_checklist` now.** It shows what is wrong: pump or filter off, bypass pump on, valve shut, scrubbers or vents mis-set, emitters on. Then `supermatter_status` for the trend, again in a minute. Countdown running: go to step 7.
2. **Call for hands at once** (parallel with step 3): `say_radio` on `Engineering` with numbers and cause, e.g. "Supermatter integrity 62%, gas 540 K, limit 450 K. Turn the freezers on and shut the emitters." Tell `Command` too below 40%. Send an engineering cyborg to `Supermatter Engine` (`cyborg_move_to`).
3. **Find the cause** and fix it:
 - **Too hot** (above limit): turn on every freezer, set its `target` to minimum (open_interface shows `min`). Make sure the bypass (pump or valve the checklist names as joining input to output) is off, then turn on `External Gas to Loop` pumps at max pressure (4500) so canister nitrogen flows in, and `Atmos to Loop` if canisters ran out. Open the **Supplemental Cooling Valve** with `ai_click`; keep the bypass pump and **Cooling Bypass Valve** off or closed where the map has them. Verify with `atmos_scan` on the chamber sensor and `pipe_trace` that gas moves.
 - **Too much power** (above 5000): switch every emitter off with `ai_click`. Stop anything adding CO2, plasma or tritium. Cold nitrogen lowers heat power; CO2 stops decay and must be removed.
 - **Too many moles** (near 1800 absorbed, "Critical coolant mass reached"): stop inflow (turn off `External Gas to Loop` and `Atmos to Loop` pumps), turn the bypass off, raise the waste pump's pressure to draw gas out; engineers can open a waste valve if the map has one (`Waste Release` on Delta and Echo; what it vents is not verified: use `pipe_trace`). Do not just add more cooling gas.
 - **Breach** (integrity falling, space next to the crystal): `look` on cameras around the chamber, send borgs with a welder or RCD, tell engineers.
 - **Something hitting it** (shots, thrown objects): tell Security the location.
4. **Re-check after each change** (about 30 s) with `supermatter_checklist`. Success: integrity stops falling or rises, temperature below the limit. Still falling: escalate, do not repeat the same step.
5. **Warn** when integrity is 40% or lower and falling, or the crystal says "DELAMINATION IMMINENT": `say_radio` on `Common`: "Supermatter delamination possible. Leave Engineering and the engine area now." `announce` once if the crew is not already leaving. Open exit doors in the area with `door_control`.
6. **Evacuate** by distance. Everyone within 20 tiles is irradiated; a long-running oxygen or plasma engine has heavy damage out to about 37 tiles. After 45 minutes of operation treat 40 tiles as unsafe; a young nitrogen-cooled engine is much smaller. Crew leave by the nearest exit, away from the chamber and space. No cyborgs inside in the final 15 seconds.
7. **Countdown starts** (damage over 100): 15 seconds (5 with a stolen sliver). If integrity recovers above 0 it stops, so keep cooling; otherwise prepare for the aftermath (step 8). Only on Cardinal can an engineer eject the crystal (button `supermatter ejection sequence`, Chief Engineer access): ask on `:e` and `:c`.
8. **`call_shuttle`** if a tesla or singularity delamination looks certain, a lot of damage is expected, or engineers are dead or absent and it cannot be recovered. Give a clear reason.
9. **Aftermath.** A tesla ball or singularity may escape; anomalies appear around the room. Keep crew away, tell Security and Command, check power with `power_management`, ask engineers for backup power (solars, SMES). Save a lesson with `memory`: cause and what worked.

## Fire on the crystal
An engineering cyborg's fire extinguisher can put out a fire on the crystal. Send one (`cyborg_move_to` a tile **next to** the crystal, never onto it): `cyborg_select_tool` "fire extinguisher", `cyborg_use_tool_self` to take the safety off, then `cyborg_use_tool_on` the crystal's tile from where it stands. **Never touch the crystal**: it consumes anything that does. Leave if integrity is under 25% or the countdown runs. Details: `borg_breach_and_fire`.

## Evacuation
When you warn, also pull your cyborgs out and send some in for the hurt: `silicon_evacuation`.

## Do not
- Max pressure is right only for the `External Gas to Loop` injection pumps. Do not raise other pumps blindly; stop injection if the chamber holds near 1800 moles: too much gas causes a singularity delamination.
- Never run more than 1 emitter on the default loop.
- Pipe upgrades are fine (`supermatter_basics`), but do not take a pump or pipe out while the crystal is delaminating or hot unless the replacement is ready to lay at once.
- Do not send crew or cyborgs into the chamber while zaps are happening (power over 5000) or integrity is below 25%.
- Do not announce a false alarm: check the reading first.
