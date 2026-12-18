name: atmospherics_basics
description: Pipe loops, pumps, filters, vents, safe gas levels
audience: both
---
# Atmospherics basics

For fixing a breach or bad air see `air_alarms`. For fire and breach events see `fire_and_breach_response`. For engines see the supermatter skills (written separately; use list_skills).

## Safe numbers (from the code)
- One atmosphere is 101.325 kPa. Air alarms warn below 50 kPa or above 325 kPa and call it a hazard below 20 kPa or above 550 kPa.
- Air alarm temperature limits: hazard at or below 270 K (cold) or at or above 340 K (hot); warning at or below 280 K or at or above 313 K. 293.15 K is room temperature (T20C), 273.15 K freezing.
- Oxygen warns below 19 and is a hazard below 16 (kPa partial pressure); carbon dioxide warns at 5 and is a hazard at 10. Gases the code marks dangerous (see below) warn at 0.2 kPa and are a hazard at 0.5 kPa. Other gases are not checked.
- Vent and air alarm pressure settings cap at 50 atmospheres (`ATMOS_PUMP_MAX_PRESSURE`). Pump output pressure is capped at 4500 kPa (`MAX_OUTPUT_PRESSURE`) and flow at 200 L/s (`MAX_TRANSFER_RATE`).

## Gases (names from the code)
Oxygen, Nitrogen, Carbon Dioxide, Plasma, Water Vapor, Nitrous Oxide (sleep), Nitrium, Tritium, BZ (hallucinogen, brain damage), Pluoxium, Hypernoblium (stops reactions). Plasma and tritium are flammable; tritium is also radioactive. Fire needs fuel, oxygen and heat: removing oxygen or heat stops it.

## The loops
Every atmos pump on the maps has a plain name; use list_interfaces to find them by name when your eye is in the room.
- **Distribution (distro) loop**: air goes from atmos to every room's vents. Pumps seen on the maps include `Air to Distro` (BoxStation, MetaStation, KiloStation), `Mix to Distro` (BoxStation, two), `Distro Staging to Distro` and `Mix to Distro Staging` (MetaStation).
- **Waste loop**: room scrubbers draw gas into it, then it is filtered. Pumps include `Waste to Filter` (all three maps), `Scrubbers to Waste` and `Waste Out` (BoxStation), `Distro to Waste` (all three maps; it dumps distro into waste, normally off), `Waste Release` (a digital valve on MetaStation and KiloStation).
- **Tank feeding**: filters named like `O2 to Pure`, `N2 to Pure`, `CO2 to Pure`, `Plasma to Pure`, `N2O to Pure` (MetaStation and KiloStation; BoxStation lacks CO2, Plasma and N2O pumps of this name) move filtered gas into the pure tanks. `Pure to Mix`, `Mix to Ports`, `Mix to Engine`, `Air to Mix` and `Unfiltered & Air to Mix` feed the mix tank and ports.
- Tank monitors are `atmos_control` computers (`air_tank`, `oxygen_tank`, `nitrogen_tank`, `carbon_tank`, `plasma_tank`, `nitrous_tank`, `mix_tank` on all three maps).
Map layouts differ: confirm a pump exists with list_interfaces, and with `pipe_trace(target)` to see what it connects to.

## Devices and their interface actions
- **Pump** (`binary/pump`): actions `power` and `pressure` (param `pressure`, target output pressure). Raising pressure pushes more gas but can overpressure a pipe.
- **Volume pump**: `power`, `rate` (param `rate`, litres per second).
- **Passive gate / pressure valve**: `power`, `pressure`.
- **Filter** (`trinary/filter`): `power`, `rate`, `toggle_filter` (param `val`, the gas to filter out).
- **Mixer** (`trinary/mixer`): `power`, `pressure`, `node1` and `node2` (param `concentration`, the ratio of each input).
- **Outlet injector**: `power`, `rate`. **Thermomachine** (heater/freezer): `power`, `target` (params `adjust`, `target`, in K).
- **Canister**: `valve`, `pressure`, `eject`, `relabel`, `shielding`.
- **Digital valve** (`Waste Release` on MetaStation and KiloStation): the interface registry has no entry for it, so you may not be able to toggle it as the AI (gap). Ask Atmospherics by radio.
Use open_interface first to read the live values, then interface_action. After a change, open_interface again and compare.
- **Vents** (supply, release gas): action via the room's air alarm: `power`, `direction`, `incheck`, `excheck`, `set_internal_pressure`, `set_external_pressure`, `overclock`. Direction `1` releases, `0` siphons.
- **Scrubbers** (remove gas): `power`, `scrubbing` (`1` scrubbing, `0` siphoning everything), `widenet` (reach neighbouring rooms), `toggle_filter`.
Vents and scrubbers are controlled with the `air_alarm` tool (one call sets all of a room's scrubbers or vents), for example `air_alarm target "#N" scrubbers {gases:"all", widenet:false} vents {checks:"internal", internal_target:0}`. The alarm's own interface still lists their refs.

## Air alarm modes
Selected modes set every vent and scrubber in the room's area. Names: Filtering (default), Automated, Contaminated, Draught, Regulate, Refill, Cycle, Siphon, Panic Siphon, Off, and emagged-only Flood and Vent siphon. Details and how to pick: `air_alarms`.

## Checks
- A room reads wrong: use `atmos_scan(target)` on the room or a machine for gas readings.
- Pipe seems dead: `pipe_trace(target)` shows what connects; a pump with `power` off does nothing.
- Do not turn pumps up to max to be safe: overpressure ruptures pipes and floods rooms. The exception is the supermatter's `External Gas to Loop` canister injection pumps, which are set to max.
- A canister wrenched onto a connector releases into the pipes by itself. Its valve releases into the room air instead: leave it closed.
