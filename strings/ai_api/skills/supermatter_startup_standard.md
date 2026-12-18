name: supermatter_startup_standard
description: Step by step supermatter start for BoxStation, MetaStation, KiloStation, RadStation and CardinalStation (the shared nitrogen-loop layout), with each map's machine names and start states.
---
# Starting the supermatter: Box, Meta, Kilo, Rad, Cardinal

Read `supermatter_basics` first. For Delta, Echo and Flan use their own startup skills. Pump, filter and freezer interface details are in `atmospherics_basics`.

## Who does what
You can set pumps, filters and freezers yourself with `open_interface` and `interface_action` when your eye (`camera_goto`) sees them. You **cannot** click emitters, digital valves, canister valves or the radiation shutter button. Ask engineers on `Engineering` (`say_radio`) or send a cyborg; if no crew can come, say so on the radio and try a cyborg (it may not be able to click them: unconfirmed).
Start the engine when engineers ask you to, or when power is failing and no engineer can do it. Do not start it unprompted if engineers are working there.

## The layout (read from the map files)
The crystal sits in a small chamber (`Supermatter Chamber`, two airlocks) with a vent pump on one side that blows coolant in and a scrubber on the other that sucks gas out. The chamber starts full of ordinary air (oxygen and nitrogen). Around it in the area `Supermatter Engine` (`Engineering` on the maps) are, with the machine names you will see in `list_interfaces`:
- `Gas to Filter`: pump from the chamber scrubbers into the filters. **On** at round start (Meta calls it `Waste to Filter`).
- Two filters, one with filter set to **nitrogen**, one with no filter set, both **off** at start. (Rad: the second is a plain filter.)
- `External Gas to Loop` x2 (Meta, Delta, Flan: unnamed): pumps that take nitrogen from two nitrogen canisters on connectors about 3 tiles from the crystal. **Off** at start. `Atmos to Loop`: pump from the station atmos system into the loop, **off**.
- Freezers (thermomachine): **off** at start (Cardinal: two of five are on).
- Digital valves: `Cooling Loop Valve` (open at start), `Cooling Bypass Valve` (closed), `Thermomachine Bypass Valve` (open on Box, Meta, Cardinal), `Supplemental Cooling Valve` (closed, Box, Meta, Cardinal).
- Emitters, welded, **off** at start: they have no interface and need a click. Spare unwelded emitters sit in storage (do not use).
- A radiation shutter button and `Radiation Chamber Shutters` (open at start) on the chamber windows. Tesla coils and grounding rods nearby carry zap power to the grid.
Which pipe goes where is not confirmed from the map; use `pipe_trace` on each pump and filter before you trust a step.

## Machines per map (offsets from the crystal: east, south, in tiles)
- **Box**: canisters N2 (-3,-3) and (3,-3); `External Gas to Loop` at (-3,-4) and (3,-4); `Atmos to Loop` (6,-5); freezers (10,1) and (10,2); `Supplemental Cooling Valve` (6,-1), (6,2); emitters (-3,9), (3,9), (-3,10) behind `Laser Room` doors; button `Radiation Shutters Control` (1,-5).
- **Meta**: N2 canisters (-3,-3), (-3,3); pumps (-4,-3), (-4,3); `Atmos to Loop` (3,4) and (-1,6); `Waste to Filter` (-5,0); freezers (0,-8), (1,-8); emitters (8,-4), (8,4), (9,4); button (-5,-1).
- **Kilo**: N2 canisters (-3,-3), (3,-3); `Atmos to Loop` (3,-6) and (-6,0); freezers (3,-8), (4,-8); no Supplemental or Thermomachine Bypass valve; emitters (-4,8), (4,8), (-4,9); button `Radiation Shutters Toggle` (1,-5).
- **Rad**: N2 canisters (-3,-3), (3,-3); `Atmos to Loop` (-5,-6) and (1,-6); freezers (-1,7), (1,7); emitters (11,-2), (12,-2), (13,-2); button (4,-1).
- **Cardinal**: N2 canisters (-3,-3), (3,-3); `Atmos to Loop` (6,-6); `Cooling Loop Bypass` is a manual valve; freezers (-11,-1..1) off and (-10,-5), (-10,-4) on; `SM Electronic Waste Vent` and `SM Manual Waste Vent` (12,-8) are open at start; emitters (-3,-10), (3,-9), (3,-8); button `Radiation Shutters` id smrad, and an emergency ejection pad: `supermatter ejection sequence` button (Chief Engineer access only).

## Steps
1. **Check the room.** `crew_manifest`, `station_status`, `area_info` for `Engineering`. `camera_goto` `Supermatter Engine`, `look`. Make sure nobody is inside the chamber, then call it out on `Engineering`.
2. **Read the crystal.** `supermatter_status`: expect inactive (no power) with integrity 100. `atmos_scan` on the `supermatter engine chamber gas sensor`: ordinary air, about 293 K. If integrity is already below 100, stop and read `supermatter_emergency`.
3. **Check the canisters.** `atmos_scan` each N2 canister: they must hold nitrogen. If a canister is missing or empty, ask an engineer or atmos tech to replace or fill it. Ask for each canister valve to be opened (you cannot).
4. **Freezers.** For each freezer: `open_interface`, then `interface_action` `power` (on), then `target` to its `min` value. Check `temperature` falling afterwards.
5. **Loop pumps.** Turn on `External Gas to Loop` x2 (`power`), leave `pressure` at its default (101 kPa) first and raise it only if `atmos_scan` shows too little flow (the limit is 4500 kPa). Only turn on `Atmos to Loop` if the canisters run low.
6. **Filters.** Turn on both filters (`power`). Leave the nitrogen filter set; do not add other gases.
7. **Valves.** Ask an engineer to confirm `Cooling Loop Valve` x2 open and `Cooling Bypass Valve` closed. Keep `Supplemental Cooling Valve` closed until the crystal is warm.
8. **Wait and watch the coolant.** `atmos_scan` the chamber sensor each minute: pressure should rise a little and the temperature drop. If nothing changes, `pipe_trace` the pumps, and ask an engineer to look.
9. **Emitters.** Only now ask an engineer to switch the emitters on (power can be cut again by switching them off, so start with fewer if the crew asks for a slow start). Say on `Engineering`: "Starting emitters on the supermatter, clear the room."
10. **Watch the first 10 minutes** with `supermatter_status` every minute: success is power (EER) rising slowly to a few thousand, temperature under the limit, integrity 100. If power passes 4000 or temperature nears the limit, ask for emitters off and read `supermatter_emergency`.
11. **Hand over.** When steady, tell `Engineering` the engine is running, check the SMES with `power_management`, set a `set_reminder` for the next check, and save the machine names and what worked with `memory`.
