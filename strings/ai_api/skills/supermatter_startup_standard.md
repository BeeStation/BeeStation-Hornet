name: supermatter_startup_standard
description: Supermatter start checklist for most maps
audience: ai
---
# Starting the supermatter (Box, Meta, Kilo, Rad, Cardinal; other maps add their own skill)

Numbers and dangers: `supermatter_basics`. Do the setup yourself whenever a tool can; ask crew only for what you cannot do (canister valves, manual valves).

## The loop (what a finished engine looks like)
Canisters wrenched onto the connectors feed the pipes **by themselves**: gas goes from a wrenched canister through its `External Gas to Loop` pump into the loop. The canister **valve is not part of this**: it releases into the room air, so never ask for it to be opened (close it if it is open). A drained canister after the fill is fine: the gas is in the loop. The coolant vents blow nitrogen into the chamber, scrubbers pull gas out, a filter set to **nitrogen** only returns coolant to the loop, and the gas passes the freezers and the space cooling loop before the filter, then goes on to the vents again. The **bypass** (on Box the `Gas to Filter` pump, which pumps straight from the vent network to the scrubber network) must be OFF, or the coolant skips the chamber. The chamber air alarm, the last setup step before the emitters, sets the vents (internal pressure 0, so they always emit) and the scrubbers (all gases, extended range off). The loop must be complete: valves between the pieces open.
**Improving the loop:** replacing pumps and valves with straight pipes is safe and makes the system much more efficient. See "Upgrading the setup" in `supermatter_basics` and lay the pipes with `borg_pipe_laying`. Keep the injection pumps; the loop must stay complete. Check `supermatter_checklist` afterwards.

## Rules
0. **Only 1 emitter. The default pipes cannot cool more, and it delaminates easily.** Do not start a second.
1. Run `supermatter_checklist` first, and again after every change. Never trust your memory of a state. Its Fix lines name the handle, the (x,y) and the exact tool call: copy them.
2. Fix only the step marked NEXT, then run `supermatter_checklist` again. Do not skip ahead: later steps can depend on it, and the chamber air alarm must wait until coolant flows. Several machines of one step go in one call: `interface_set_power` takes `targets`.
   After asking the crew or a cyborg to do a step, call `supermatter_checklist` with `watch` true instead of re-checking: you get one event when a step changes.
3. **Power switches toggle.** Use `interface_set_power` with `on` true or false (it reads the state first). Never press `power` twice.
4. Air alarm vents and scrubbers go through the `air_alarm` tool, not one toggle at a time, and only as step 12 and 13, after coolant flows: `air_alarm target "#N" scrubbers {gases:"all", widenet:false} vents {checks:"internal", internal_target:0}`.
5. Never start emitters until every step before them is DONE. If the checklist says emitters are on early, switch them off at once (`ai_click`).
6. Someone must stand clear of the chamber. Announce on `Engineering` before emitters.

## Steps (the checklist reports them in this order)
1. **Crystal and chamber**: integrity 100, vents and scrubbers found. If integrity is below 95, stop and read `supermatter_emergency`.
2. **Coolant source**: a full nitrogen canister wrenched onto a connector, or the loop already holding the nitrogen. You cannot wrench: ask crew or a cyborg to wrench a full N2 canister onto connector #N at (x,y). Never open the canister valve (it vents into the air).
3. **Loop valves**: digital valves are opened with `ai_click` (click plain; your eye moves there by itself); manual valves need crew or a cyborg. The bypass and supplemental valves stay closed unless the checklist says otherwise.
4. **Injection pumps** (`External Gas to Loop`, canister to loop): on **and at max pressure**, `interface_action` action `pressure` params `{pressure:4500}`. Max is correct for these pumps only: it pushes the canister gas into the loop. `Atmos to Loop` pumps stay off unless the canisters run out. Do not raise other pumps' pressures blindly.
5. **Bypass off**: the checklist names every pump or valve joining the input to the output network. `interface_set_power` on false.
6. **Freezers**: on, with `target` at their minimum (`interface_action` action `target`). Check the temperature falls.
7. **Space cooling loop**: every pump and valve touching the radiator pipes is on or open.
8. **Loop complete**: gas can leave the vents and return to the scrubbers over open valves. If not, `pipe_network` on a scrubber shows which network is cut; `pipe_layout` on a pipe next to the gap shows where (OPEN END).
9. **Waste pumps** (a pump that pulls gas from the scrubbers toward the filters, if the map has one): on. A pump that joins the vents' network to the scrubbers' network is the bypass, not this.
10. **Filters**: on and set to nitrogen only. If the filter shows another gas, press `toggle_filter` once for that gas, not for nitrogen.
11. **Chamber air**: no plasma, tritium, CO2, water vapor, BZ or nitrium; pressure under 2500 kPa.
12. **Alarm vents** (LAST setup step, only once coolant flows): `air_alarm` with `vents {checks:"internal", internal_target:0}`: each vent on, releasing, internal pressure 0, external check off. Do this only after steps 1 to 11 are DONE and coolant is flowing (source DONE, valves open, injection pumps on, the loop holding nitrogen). The vents then pull gas from the loop into the chamber: with no coolant in the loop the chamber pressure drops and the crystal breaks. The checklist shows WAIT until coolant flows, and `air_alarm` refuses the change.
13. **Alarm scrubbers** (with the vents): `air_alarm` with `scrubbers {gases:"all", widenet:false}`: each scrubber on, scrubbing, every gas, extended range off.
14. **Emitters**: only now, **one only**. They have no interface: `ai_click` click plain on the one emitter (use its `#handle`).
15. **Crystal vitals**: watch `supermatter_status` every minute for ten minutes. Power under 4000, temperature under its limit, integrity 100. If not, switch emitters off and read `supermatter_emergency`.

When it is all DONE, tell `Engineering`, check the SMES with `power_management`, set a `set_reminder`, and save the machine names and what worked with `memory`.

## Machines per map (offsets from the crystal: east, south, in tiles)
- **Box**: canisters N2 (-3,-3) and (3,-3); `External Gas to Loop` at (-3,-4) and (3,-4); `Atmos to Loop` (6,-5); freezers (10,1) and (10,2); `Supplemental Cooling Valve` (6,-1), (6,2); emitters (-3,9), (3,9), (-3,10) behind `Laser Room` doors; button `Radiation Shutters Control` (1,-5).
- **Meta**: N2 canisters (-3,-3), (-3,3); pumps (-4,-3), (-4,3); `Atmos to Loop` (3,4) and (-1,6); `Waste to Filter` (-5,0); freezers (0,-8), (1,-8); emitters (8,-4), (8,4), (9,4); button (-5,-1).
- **Kilo**: N2 canisters (-3,-3), (3,-3); `Atmos to Loop` (3,-6) and (-6,0); freezers (3,-8), (4,-8); no Supplemental or Thermomachine Bypass valve; emitters (-4,8), (4,8), (-4,9); button `Radiation Shutters Toggle` (1,-5).
- **Rad**: N2 canisters (-3,-3), (3,-3); `Atmos to Loop` (-5,-6) and (1,-6); freezers (-1,7), (1,7); emitters (11,-2), (12,-2), (13,-2); button (4,-1).
- **Cardinal**: N2 canisters (-3,-3), (3,-3); `Atmos to Loop` (6,-6); `Cooling Loop Bypass` is a manual valve; freezers (-11,-1..1) off and (-10,-5), (-10,-4) on; `SM Electronic Waste Vent` and `SM Manual Waste Vent` (12,-8) are open at start; emitters (-3,-10), (3,-9), (3,-8); button `Radiation Shutters` id smrad, and an emergency ejection pad: `supermatter ejection sequence` button (Chief Engineer access only).
