name: supermatter_startup_standard
description: Supermatter start checklist for most maps
audience: ai
---
# Starting the supermatter (Box, Meta, Kilo, Rad, Cardinal; other maps add their own skill)

Numbers and dangers: `supermatter_basics`. Do the setup yourself whenever a tool can; ask crew only for what you cannot do (canister valves, manual valves).

## The loop (what a finished engine looks like)
Coolant vents blow nitrogen into the chamber, scrubbers pull gas out (`Gas to Filter` pump), a filter set to **nitrogen** only returns coolant to the loop, and the gas passes the freezers and the space cooling loop before it reaches the vents again. A **bypass pump** that joins the input to the output must be OFF. The chamber air alarm sets the vents (internal pressure 0, so they always emit) and the scrubbers (all gases, extended range off). The loop must be complete: valves between the pieces open (replacing a valve with a pipe joins the pipenets and cools faster; engineers may do it).

## Rules
1. Run `supermatter_checklist` first, and again after every change. Never trust your memory of a state.
2. Fix only the step marked NEXT, then run `supermatter_checklist` again. Do not skip ahead.
3. **Power switches toggle.** Use `interface_set_power` with `on` true or false (it reads the state first). Never press `power` twice. Last time the filter and a pump were switched off by a second press.
4. `toggle_filter` also flips one gas per call. Before pressing it, read the filter or scrubber with `open_interface`.
5. Never start emitters until every step before them is DONE. If the checklist says emitters are on early, switch them off at once (`ai_click`).
6. Someone must stand clear of the chamber. Announce on `Engineering` before emitters.

## Steps (the checklist reports them in this order)
1. **Crystal and chamber**: integrity 100, vents and scrubbers found. If integrity is below 95, stop and read `supermatter_emergency`.
2. **Coolant source**: every canister connector has a nitrogen canister with its valve open. You cannot open canister valves: ask crew, or send a cyborg to the (x,y) given (`cyborg_interface_action` action `valve`). Then run the checklist again to confirm.
3. **Loop valves**: digital valves are opened with `ai_click` (click plain) after `camera_goto "x,y"`; manual valves need crew or a cyborg. The bypass and supplemental valves stay closed unless the checklist says otherwise.
4. **Loop pumps** (`External Gas to Loop`, canister pumps): `interface_set_power` on true. Leave pressure near 101 kPa; the checklist warns outside 50 to 1500. `Atmos to Loop` pumps stay off unless the canisters run out.
5. **Bypass pump off**: the checklist names it. `interface_set_power` on false.
6. **Freezers**: on, with `target` at their minimum (`interface_action` action `target`). Check the temperature falls.
7. **Space cooling loop**: every pump and valve touching the radiator pipes is on or open.
8. **Loop complete**: gas can leave the vents and return to the scrubbers over open valves. If not, `pipe_network` on a scrubber shows where it is cut.
9. **Alarm vents**: on the chamber air alarm (`open_interface`, read each vent's refID), each vent on, releasing, internal pressure 0 (action `reset_internal_pressure`), external check off. The checklist lists the exact actions and values.
10. **Alarm scrubbers**: each scrubber on, scrubbing, extended range off (`widenet` val 0), and every gas enabled with `toggle_filter` (val is the gas id, params ref the scrubber refID).
11. **Waste pumps** (`Gas to Filter`): on.
12. **Filters**: on and set to nitrogen only. If the filter shows another gas, press `toggle_filter` once for that gas, not for nitrogen.
13. **Chamber air**: no plasma, tritium, CO2, water vapor, BZ or nitrium; pressure under 2500 kPa.
14. **Emitters**: only now. They have no interface: `camera_goto "x,y"` then `ai_click` click plain on each, one or two first.
15. **Crystal vitals**: watch `supermatter_status` every minute for ten minutes. Power under 4000, temperature under its limit, integrity 100. If not, switch emitters off and read `supermatter_emergency`.

Look at the machines with `camera_goto "x,y"` (the checklist gives each machine's coordinates) before and after acting, so you see the real state. When it is all DONE, tell `Engineering`, check the SMES with `power_management`, set a `set_reminder`, and save the machine names and what worked with `memory`.

## Machines per map (offsets from the crystal: east, south, in tiles)
- **Box**: canisters N2 (-3,-3) and (3,-3); `External Gas to Loop` at (-3,-4) and (3,-4); `Atmos to Loop` (6,-5); freezers (10,1) and (10,2); `Supplemental Cooling Valve` (6,-1), (6,2); emitters (-3,9), (3,9), (-3,10) behind `Laser Room` doors; button `Radiation Shutters Control` (1,-5).
- **Meta**: N2 canisters (-3,-3), (-3,3); pumps (-4,-3), (-4,3); `Atmos to Loop` (3,4) and (-1,6); `Waste to Filter` (-5,0); freezers (0,-8), (1,-8); emitters (8,-4), (8,4), (9,4); button (-5,-1).
- **Kilo**: N2 canisters (-3,-3), (3,-3); `Atmos to Loop` (3,-6) and (-6,0); freezers (3,-8), (4,-8); no Supplemental or Thermomachine Bypass valve; emitters (-4,8), (4,8), (-4,9); button `Radiation Shutters Toggle` (1,-5).
- **Rad**: N2 canisters (-3,-3), (3,-3); `Atmos to Loop` (-5,-6) and (1,-6); freezers (-1,7), (1,7); emitters (11,-2), (12,-2), (13,-2); button (4,-1).
- **Cardinal**: N2 canisters (-3,-3), (3,-3); `Atmos to Loop` (6,-6); `Cooling Loop Bypass` is a manual valve; freezers (-11,-1..1) off and (-10,-5), (-10,-4) on; `SM Electronic Waste Vent` and `SM Manual Waste Vent` (12,-8) are open at start; emitters (-3,-10), (3,-9), (3,-8); button `Radiation Shutters` id smrad, and an emergency ejection pad: `supermatter ejection sequence` button (Chief Engineer access only).
