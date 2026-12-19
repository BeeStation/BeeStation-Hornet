name: supermatter_startup_delta
description: Supermatter start on Delta: machine names and differences
audience: ai
---
# Starting the supermatter: DeltaStation

The crystal sits in `Supermatter Chamber` (two `Supermatter Chamber` airlocks) inside the area `Atmospherics Engine`, not Engineering: the engine is run next to Atmospherics. The loop is the same idea as `supermatter_startup_standard` (vent pump in, scrubber out, `Gas to Filter` pump, two nitrogen filters, freezers, nitrogen canisters). Follow the steps and the safety rules there, and use these names. Read `supermatter_basics` for the numbers.

**Only 1 emitter: the default pipes cannot cool more and it delaminates easily. Pump-free pipes cool better: `borg_pipe_laying`.**

## Machines (offsets from the crystal: east, south, in tiles)
- Sensor: `supermatter engine chamber gas sensor` (0,1). It starts with ordinary air.
- `Gas to Filter` pump (0,5): **on** at start. The checklist decides by the pipes whether it joins the input to the output network: if so it is the bypass and must be OFF.
- Two filters, both set to **nitrogen** on the map: a critical filter at (-4,-4) and one named `nitrogen filter` at (-6,3). Neither is on at start (unlike the standard layout there is no unset filter).
- Nitrogen canisters (-3,3), (3,3) on connectors; the two pumps between them and the loop at (-3,4) and (3,4) have **no name** (they are the `External Gas to Loop` pumps): **off** at start; turn them on and set pressure to max (4500). A wrenched canister feeds the pipes by itself; its valve only vents to the air. Find them in `list_interfaces`.
- `Atmos to Gas` pump (7,2) (from the atmos mix into the loop) and `Gas Harvesting to Cooling Loop` pump (-8,4): **off** at start.
- Freezers (-8,1), (-8,2): **off** at start.
- Digital valves: `Cooling Loop Valve` (-7,-3) and (-7,5) **open**; `Cooling Bypass Valve` (-6,-2) and `Supplemental Cooling Valve` (-7,0) **closed**; `Waste Release` (6,12) closed (not verified what it vents). `ai_click` flips digital valves.
- Emitters, five, welded, **off**: (-6,-6), (-5,-6), (-4,-6), (5,-6), (6,-6), reached through the `Reflector Access` airlocks at (-2,-6) and (2,-6). No interface: `ai_click` them.
- Button `Radiation Shutters Control` (-1,5). The `Radiation Chamber Shutters` start open.
- A separate atmospherics side holds the heaters, `Port to Turbine`, `Air to Pure`, `CO2 to Pure` and `O2 to Pure` pumps (atmospherics machines nearby; not confirmed to be part of the crystal loop, so leave them alone).

## Using it
Follow `supermatter_startup_standard` exactly: `supermatter_checklist`, fix NEXT, check again, emitters last. The checklist finds these machines by following the pipes, so its names and (x,y) are the truth if they differ from the offsets above. Switch machines with `interface_set_power` (never press a power toggle twice).
- Look at `Atmospherics Engine` and the turbine door `Turbine Generator Access`; tell Atmospherics as well as Engineering on the radio.
- Both filters are set to nitrogen on the map: both must be on. `Gas Harvesting to Cooling Loop` is optional.
- Digital valves are flipped with `ai_click` (your eye moves there by itself); open `Cooling Loop Valve`, keep `Cooling Bypass Valve` and `Supplemental Cooling Valve` closed unless the checklist says otherwise. `Waste Release` stays closed.
- Emitters: five. Turn on only one.
