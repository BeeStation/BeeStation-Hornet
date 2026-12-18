name: supermatter_startup_flan
description: Starting the supermatter on FlandStation: machine names, offsets and start states, volume pump, manual coolant valve and a mixer. Read with supermatter_startup_standard.
---
# Starting the supermatter: FlandStation

The crystal sits in `Supermatter Chamber` (airlocks at (-5,0) and (-2,0)) in the area `Supermatter Engine Room`. The loop idea matches `supermatter_startup_standard` (vent pump in, scrubber out, a pump into the filters, filters, freezers, nitrogen canisters), but the details differ. Follow its steps and rules with these names. Numbers: `supermatter_basics`.

## Machines (offsets from the crystal: east, south, in tiles)
- Sensor `supermatter engine chamber gas sensor` (-1,0). Ordinary air at start.
- `Gas to Filter` here is a **volume pump** (-6,0), **off** at start: turn it on (`power`) and set `rate` (litres per second, up to 200).
- Filters: critical `nitrogen filter` at (4,3) (**nitrogen**) and an unset filter at (4,-2). Both **off**. A mixer at (11,5), **off**.
- Nitrogen canisters (-3,-3), (-3,3); `External Gas to Loop` pumps (-4,-3), (-4,3), **off**. `Atmos to Gas` pump (-6,-6), **off**.
- Freezers: (13,4), (0,12), (1,12), **off**. Heaters in the same area (-9,13), (-15,13): do not turn them on.
- Valves: `Cooling Bypass Valve` (3,5) and `Supplemental Cooling Valve` at (-1,6), (3,8), (2,10), all digital and **closed**. There is **no** `Cooling Loop Valve`. `SM Coolant Loop` (-11,13) is an ordinary manual valve (state not read), in the atmospherics area. Neither kind can be flipped by you; ask an engineer.
- Emitters, six, welded, **off**: (8,-6), (8,-4), (8,-3), (14,-6), (14,-4), (14,-2). They sit behind the `Laser Room` door (7,-1). Four spare unwelded emitters are at (-4,11), (-3,11), (-4,12), (-3,12).
- Button `Radiation Shutters Control` (-6,2); `Radiation Chamber Shutters` at (-1..1,-4) and (-1..1,4) start open.
- Extra: a `Lil Pump` portable pump (0,-7), a power monitoring console (-11,-4), and a waste-loop area with `Distro to Waste`, `Air to Distro` and `Mix to Filter` pumps. Leave the waste loop alone.

## Differences from the standard flow
1. Step 5: besides the two `External Gas to Loop` pumps, turn on `Gas to Filter` first, because it is off here.
2. Step 6: turn on the `nitrogen filter`; the unset filter only needs to be on if gas is backing up before the filters.
3. Step 7: valves are all closed by default; ask an engineer to open `SM Coolant Loop` (and check with `pipe_trace` what is on each side) before relying on the freezers. Keep `Supplemental Cooling Valve` closed until the crystal is warm.
4. Freezers: three machines, with two close together at (0,12) and (1,12) away from the chamber. Check them all.
5. Emitters: six. Ask for fewer at first.
6. The pipe routing of this layout is not confirmed from the map: `pipe_trace` each pump before changing it.
