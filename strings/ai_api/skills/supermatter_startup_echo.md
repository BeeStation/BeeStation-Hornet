name: supermatter_startup_echo
description: Starting the supermatter on EchoStation: machine names, offsets and start states, six freezers and no digital cooling valves. Read with supermatter_startup_standard.
---
# Starting the supermatter: EchoStation

The crystal sits in `Supermatter Chamber` (two airlocks), in the area `Supermatter Engine` inside Engineering. The loop idea is the same as `supermatter_startup_standard` (vent pump in, scrubber out, `Gas to Filter` pump, filters, freezers, nitrogen canisters): follow its steps and rules and use these names. Numbers: `supermatter_basics`.

## Machines (offsets from the crystal: east, south, in tiles)
- Sensor `supermatter engine chamber gas sensor` (0,-1). The chamber starts with ordinary air.
- `Gas to Filter` pump (0,-5): **on** at start.
- Two critical filters at (-3,3) (set to **nitrogen**) and (1,3) (no filter set). Both **off** at start.
- Nitrogen canisters (5,-4), (5,-3); `External Gas to Loop` pumps (4,-4), (4,-3): **off** at start. `Atmos to Loop` pumps (-4,-6) and (4,-6): **off**.
- **Six freezers**, all **off**: (-5,-2), (-5,-1), (-5,0), (-5,1) on the west side of the chamber, and (5,0), (5,1) on the east side. Turn them all on and set each `target` to its `min`.
- There are **no** digital `Cooling Loop`, `Cooling Bypass` or `Supplemental Cooling` valves near the crystal on this map, so there is nothing to ask engineers to flip for cooling. A digital `Waste Release` valve at (-6,2) belongs to the waste side (not verified what it vents); do not open it during a start.
- Emitters, welded, **off**, three: (5,4), (3,5), (7,5). No interface; ask an engineer to click them.
- Button `Radiation shutters Toggle` (3,-1) (Engineering access). The `Radiation Chamber Shutters` start open.
- A spare set of three unwelded emitters sits at (11,-6), (12,-7), (12,-6); do not use them.
- The incinerator, fuel pumps and tank computers west of the crystal belong to Atmospherics; leave them.

## Differences from the standard flow
1. Step 4 (freezers): six machines, so do all of them and check each with `open_interface`.
2. Step 7 (valves) does not apply. Instead use `pipe_trace` on `Gas to Filter` and on a freezer to see the loop.
3. Steps 5, 6, 8 to 11: as in the standard skill, using these names.
4. If a freezer will not turn on, check power with `area_info` for `Supermatter Engine`.
