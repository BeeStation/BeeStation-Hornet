name: supermatter_startup_delta
description: Starting the supermatter on DeltaStation: machine names, offsets and start states, and how the flow differs from the standard layout. Read with supermatter_startup_standard.
---
# Starting the supermatter: DeltaStation

The crystal sits in `Supermatter Chamber` (two `Supermatter Chamber` airlocks) inside the area `Atmospherics Engine`, not Engineering: the engine is run next to Atmospherics. The loop is the same idea as `supermatter_startup_standard` (vent pump in, scrubber out, `Gas to Filter` pump, two nitrogen filters, freezers, nitrogen canisters). Follow the steps and the safety rules there, and use these names. Read `supermatter_basics` for the numbers.

## Machines (offsets from the crystal: east, south, in tiles)
- Sensor: `supermatter engine chamber gas sensor` (0,1). It starts with ordinary air.
- `Gas to Filter` pump (0,5): **on** at start.
- Two filters, both set to **nitrogen** on the map: a critical filter at (-4,-4) and one named `nitrogen filter` at (-6,3). Neither is on at start (unlike the standard layout there is no unset filter).
- Nitrogen canisters (-3,3), (3,3) on connectors; the two pumps between them and the loop at (-3,4) and (3,4) have **no name** (they are the `External Gas to Loop` pumps): **off** at start. Find them in `list_interfaces`.
- `Atmos to Gas` pump (7,2) (from the atmos mix into the loop) and `Gas Harvesting to Cooling Loop` pump (-8,4): **off** at start.
- Freezers (-8,1), (-8,2): **off** at start.
- Digital valves: `Cooling Loop Valve` (-7,-3) and (-7,5) **open**; `Cooling Bypass Valve` (-6,-2) and `Supplemental Cooling Valve` (-7,0) **closed**; `Waste Release` (6,12) closed (not verified what it vents). You cannot flip digital valves; ask an engineer.
- Emitters, five, welded, **off**: (-6,-6), (-5,-6), (-4,-6), (5,-6), (6,-6), reached through the `Reflector Access` airlocks at (-2,-6) and (2,-6). No interface; ask an engineer to click them.
- Button `Radiation Shutters Control` (-1,5). The `Radiation Chamber Shutters` start open.
- A separate atmospherics side holds the heaters, `Port to Turbine`, `Air to Pure`, `CO2 to Pure` and `O2 to Pure` pumps (atmospherics machines nearby; not confirmed to be part of the crystal loop, so leave them alone).

## Differences from the standard flow
1. Step 1 of the standard flow: look at `Atmospherics Engine` and the turbine door `Turbine Generator Access`; tell Atmospherics as well as Engineering on the radio.
2. Steps 4 to 6: use the names above. Turn on the two freezers, the two nitrogen pumps and both nitrogen filters. Turn on `Gas Harvesting to Cooling Loop` only if the loop pressure is low.
3. Emitters: five. Ask for fewer at first and add more only if power stays under about 3000.
4. If anything is unclear, use `pipe_trace` on a pump before changing it. The routing of the pipes is not confirmed from the map.
