name: power_management
description: Reading and managing station power: SMES input and output, APC breakers and channels, power shortages, big power users, solars pointer.
---
# Power management

Engines are covered in the supermatter skills (use list_skills) and solar wiring in `solar_wiring`. This skill is about the grid, SMES and APCs.

## Layout
- Engineering has `SMES` units; the area `Engineering SMES` is the engineering SMES room (BoxStation, MetaStation and KiloStation all have `smes/engineering` entries on the map, plus other SMES elsewhere). Each room also has an APC. Solars are in the `Fore`, `Aft`, `Port` and `Starboard` solar areas.
- Use `power_trace(target)` for a device's powernet supply, load and connected producers and consumers; `cable_scan(range)` for visible cables and loose ends; `solar_status(name)` for solar output. These are read-only.
- The power monitor console (`PowerMonitor`) and the tablet program `power_monitor` list grids and APCs: open it with open_interface if one is in view or on your tablet.

## SMES (interface `Smes`)
Data: `capacityPercent`, `inputAttempt`, `inputting`, `inputLevel`, `inputLevelMax`, `outputAttempt`, `outputting`, `outputLevel`, `outputLevelMax`, `outputUsed`. Default input and output are 50 kW each, maximum 200 kW each.
Actions:
- `tryinput`: toggle whether it charges. `tryoutput`: toggle whether it feeds the grid.
- `input` / `output`: param `target` = `min`, `max`, or a number in W (0 to the max). `adjust` also exists, but interface params must be non-negative, so use `target`.
Flow to fix low grid power:
1. Open each SMES; read `capacityPercent` and `outputUsed`.
2. If `outputAttempt` is false, press `tryoutput`. If output is below the grid's draw, set `output` target to `max`.
3. If charge is falling and engines produce power, raise `input` to `max` so it charges; if the grid is starving, lower `input` or press `tryinput` to stop charging.
4. Re-read after about 10 seconds. Success: `outputting` true and `outputUsed` near the load, `capacityPercent` stable or rising. If `inputting` stays false with `inputAttempt` true, input has no supply: use `power_trace`.
Do not turn off SMES output on the main grid unless your laws and the situation demand it: every room goes dark.

## APCs (interface `Apc`)
Data: `isOperating`, `externalPower`, `powerCellStatus`, `chargeMode`, `totalLoad`, `locked`, and a `powerChannels` list of Equipment, Lighting and Environment with their `powerLoad` and `status`.
Actions: `breaker` (toggles the whole APC), `channel` with one param (`eqp`, `lgt` or `env`) set to `1` off, `2` on, `3` auto; `charge` toggles cell charging; `lock`, `cover`, `toggle_nightshift`, `emergency_lighting`, `reboot` (clears a failure). `overload` breaks lights: never use it on crew areas.
- Channel `1` means off only while the cell has charge; auto channels (`3`) turn themselves off when the cell is low and on when it recovers.
- Lighting off saves power but blinds cameras in dark rooms. Environment off turns off air vents and scrubbers. Do not switch environment off in occupied rooms.
- If an APC action is refused, the APC may be locked or its AI control cut; ask Engineering.
- Your own APC: if it fails you run on backup then shut down. Tell Engineering on the radio.

## Power shortages
1. Alerts and the power monitor show areas with low or no power. A cell at 0 percent with `externalPower` poor means the grid is short.
2. Find the cause: SMES empty, engine off, cables cut (`cable_scan`), or a huge load (`power_trace`).
3. Reduce load: turn Lighting or Equipment off in empty, unimportant rooms (maintenance, storage) using `channel`. Keep Medbay, Atmospherics, Engineering, Security, the AI core and Telecomms on.
4. Report on the Engineering channel with the SMES percentage and affected areas.
Big loads seen in code: emitters, thermomachines, and vents or scrubbers running at max. Check the real figures with `power_trace` rather than guessing.

## Solars
Control computer `SolarControl`: `tracking` (param `mode`), `azimuth`, `azimuth_rate`, `refresh`. Wiring and connection problems: see `solar_wiring`.
