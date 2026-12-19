name: supermatter_startup_echo
description: Supermatter start on Echo: machine names and differences
audience: ai
---
# Starting the supermatter: EchoStation

The crystal sits in `Supermatter Chamber` (two airlocks), in the area `Supermatter Engine` inside Engineering. The loop idea is the same as `supermatter_startup_standard` (vent pump in, scrubber out, `Gas to Filter` pump, filters, freezers, nitrogen canisters): follow its steps and rules and use these names. Numbers: `supermatter_basics`.

**Only 1 emitter: the default pipes cannot cool more and it delaminates easily. Pump-free pipes cool better: `borg_pipe_laying`.**

## Machines (offsets from the crystal: east, south, in tiles)
- Sensor `supermatter engine chamber gas sensor` (0,-1). The chamber starts with ordinary air.
- `Gas to Filter` pump (0,-5): **on** at start. If the checklist says it joins the input to the output network it is the bypass: turn it OFF.
- Two critical filters at (-3,3) (set to **nitrogen**) and (1,3) (no filter set). Both **off** at start.
- Nitrogen canisters (5,-4), (5,-3); `External Gas to Loop` pumps (4,-4), (4,-3): **off** at start; turn them on at max pressure (4500). A wrenched canister feeds the pipes by itself; its valve only vents to the air. `Atmos to Loop` pumps (-4,-6) and (4,-6): **off**.
- **Six freezers**, all **off**: (-5,-2), (-5,-1), (-5,0), (-5,1) on the west side of the chamber, and (5,0), (5,1) on the east side. Turn them all on and set each `target` to its `min`.
- There are **no** digital `Cooling Loop`, `Cooling Bypass` or `Supplemental Cooling` valves near the crystal on this map, so there is nothing to ask engineers to flip for cooling. A digital `Waste Release` valve at (-6,2) belongs to the waste side (not verified what it vents); do not open it during a start.
- Emitters, welded, **off**, three: (5,4), (3,5), (7,5). No interface: `ai_click` them.
- Button `Radiation shutters Toggle` (3,-1) (Engineering access). The `Radiation Chamber Shutters` start open.
- A spare set of three unwelded emitters sits at (11,-6), (12,-7), (12,-6); do not use them.
- The incinerator, fuel pumps and tank computers west of the crystal belong to Atmospherics; leave them.

## Using it
Follow `supermatter_startup_standard` exactly: `supermatter_checklist`, fix NEXT, check again, emitters last. The checklist finds these machines by following the pipes, so its names and (x,y) are the truth if they differ from the offsets above. Switch machines with `interface_set_power` (never press a power toggle twice).
- Six freezers: the checklist lists each; all must be on with target at their minimum.
- No digital cooling valves on this map, so valve steps are trivially DONE. `Waste Release` (-6,2) stays closed.
- If a freezer will not turn on, check power with `area_info` for `Supermatter Engine`.
