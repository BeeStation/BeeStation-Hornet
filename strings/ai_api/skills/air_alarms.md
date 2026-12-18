name: air_alarms
description: Fixing a breach, a contaminated room or bad temperature with air alarm modes, and sealing off the area with doors. Real mode names and interface actions.
---
# Air alarms

Each room has an air alarm. As an AI you can use it (unless AI control is disabled on it: then your actions are refused). Its interface is `AirAlarm`, a machine in view shown by list_interfaces.

## Reading it
1. `camera_goto` to the room, then `list_interfaces`; open the air alarm with `open_interface`.
2. Read pressure, temperature and each gas against the limits in `atmospherics_basics`. `dangerLevel` and the lists of vents and scrubbers (with refs) show up in the data.
3. Cross-check with `atmos_scan(target)` and `look` for fire, smoke or people.

## Modes (action `mode`, param `mode` = the mode's `path` from the modes list in the data)
Use the path text exactly as given. Do not guess it.
- **Filtering**: vents release to 1 atmosphere, scrubbers remove carbon dioxide only. Normal.
- **Automated**: Filtering that switches to Regulate when the room is below 273.15 K.
- **Contaminated**: scrubbers remove every gas except oxygen and nitrogen and reach neighbouring rooms (`widenet`). Use for plasma, N2O, tritium, BZ and so on.
- **Draught**: vents release to 2 atmospheres and scrubbers siphon: swaps air without fully emptying.
- **Regulate**: replaces air to move temperature toward 293 K, then returns to Automated once between 283 K and 313 K.
- **Refill** (danger): vents at 3 atmospheres. Fixes low pressure after a breach is sealed.
- **Cycle** (danger): vents off, scrubbers siphon everything with widenet; below ~5 percent atmosphere it switches to Automated to refill.
- **Siphon** (danger): vents off, scrubbers siphon without refilling.
- **Panic Siphon** (danger): like Siphon with widenet: fast evacuation. Used to remove burning or toxic gas; people in the room will suffocate if there is no air.
- **Off**: shuts vents and scrubbers.
- **Flood** and **Vent siphon**: only on an emagged alarm; the malf module Air Alarm Safety Override enables dangerous modes. Only a malfunctioning AI should use these, and never on crew you must protect.
Flood floods the room with the internal pipe gas; it can kill. Do not use it unless your laws demand it.

## Flows
**Contaminated room (plasma, N2O, CO2 high)**
1. Open the alarm and read gas levels. Make sure nobody inside is incapacitated needing air.
2. Choose `Contaminated`, or `Panic Siphon` if it is burning or lethal and nobody needs air.
3. Re-read every ~10 seconds with open_interface. Success: the bad gas falls below warning thresholds and the danger level clears.
4. When clean, choose `Refill` (if pressure is low) then `Automated`. If the scrubbers stay at 0, check that the waste loop pumps (`Waste to Filter`) are on and the atmos room is powered.

**Breach (low pressure, space)**
1. Find the hole with cameras and `look`; shut doors with `door_control` (see below) so air stops escaping elsewhere.
2. Set the breached room's alarm to `Off` or `Siphon` so you do not feed vacuum. Radio Engineering (`say_radio` channel Engineering) with location.
3. After engineers seal it, `Refill` the room, then `Automated`.

**Cold or hot room**: `Regulate` (not `Refill`). Watch temperature; if it does not move, the supply is the issue: use `pipe_trace` on the room's vents and check thermomachines in atmos.

## Isolating with doors
- `door_control` actions: open, close, bolt, unbolt, electrify, unelectrify, emergency access, bolt lights. Close and bolt airlocks around the contaminated or breached area; keep a route open for people to leave first and say so on the radio.
- There is no tool for firelocks or fire alarms (they close automatically on fire or pressure alarms). Do not trap crew: Bolt only when your laws allow and nobody is inside who must leave.

## Other actions
`alarm` and `reset` on the alarm raise or clear the atmos alarm; `set_threshold` and `reset_threshold` change limits (do not widen limits to silence an alarm). `lock` toggles the alarm lock; check it still answers after the change.
