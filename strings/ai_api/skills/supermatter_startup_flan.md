name: supermatter_startup_flan
description: Supermatter start on Flan: machine names and differences
audience: ai
---
# Starting the supermatter: FlandStation

The crystal sits in `Supermatter Chamber` (airlocks at (-5,0) and (-2,0)) in the area `Supermatter Engine Room`. The loop idea matches `supermatter_startup_standard` (vent pump in, scrubber out, a pump into the filters, filters, freezers, nitrogen canisters), but the details differ. Follow its steps and rules with these names. Numbers: `supermatter_basics`.

**Only 1 emitter: the default pipes cannot cool more and it delaminates easily. Pump-free pipes cool better: `borg_pipe_laying`.**

## Machines (offsets from the crystal: east, south, in tiles)
- Sensor `supermatter engine chamber gas sensor` (-1,0). Ordinary air at start.
- `Gas to Filter` here is a **volume pump** (-6,0), **off** at start: turn it on (`power`) and set `rate` (litres per second, up to 200).
- Filters: critical `nitrogen filter` at (4,3) (**nitrogen**) and an unset filter at (4,-2). Both **off**. A mixer at (11,5), **off**.
- Nitrogen canisters (-3,-3), (-3,3); `External Gas to Loop` pumps (-4,-3), (-4,3), **off**: turn them on at max pressure (4500). A wrenched canister feeds the pipes by itself; its valve only vents to the air. `Atmos to Gas` pump (-6,-6), **off**.
- Freezers: (13,4), (0,12), (1,12), **off**. Heaters in the same area (-9,13), (-15,13): do not turn them on.
- Valves: `Cooling Bypass Valve` (3,5) and `Supplemental Cooling Valve` at (-1,6), (3,8), (2,10), all digital and **closed**. There is **no** `Cooling Loop Valve`. `SM Coolant Loop` (-11,13) is an ordinary manual valve (state not read), in the atmospherics area. Digital valves: `ai_click`. Manual valves: ask crew or a cyborg.
- Emitters, six, welded, **off**: (8,-6), (8,-4), (8,-3), (14,-6), (14,-4), (14,-2). They sit behind the `Laser Room` door (7,-1). Four spare unwelded emitters are at (-4,11), (-3,11), (-4,12), (-3,12).
- Button `Radiation Shutters Control` (-6,2); `Radiation Chamber Shutters` at (-1..1,-4) and (-1..1,4) start open.
- Extra: a `Lil Pump` portable pump (0,-7), a power monitoring console (-11,-4), and a waste-loop area with `Distro to Waste`, `Air to Distro` and `Mix to Filter` pumps. Leave the waste loop alone.

## Using it
Follow `supermatter_startup_standard` exactly: `supermatter_checklist`, fix NEXT, check again, emitters last. The checklist finds these machines by following the pipes, so its names and (x,y) are the truth if they differ from the offsets above. Switch machines with `interface_set_power` (never press a power toggle twice).
- `Gas to Filter` is a volume pump here and is off at start: the waste pumps step covers it; set `rate` with `interface_action` action `rate` if flow is slow.
- Valves are all closed by default: digital ones with `ai_click`, the manual `SM Coolant Loop` (-11,13) needs crew or a cyborg. Keep `Supplemental Cooling Valve` closed until the crystal is warm.
- Three freezers, two close together at (0,12) and (1,12). Heaters nearby must stay off.
- Emitters: six, but turn on only one.
