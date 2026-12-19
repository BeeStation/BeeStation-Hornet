name: air_alarms
description: Fix breaches and bad air with air alarm modes
audience: both
---
# Air alarms

Each room has an air alarm. As an AI you can use it (unless AI control is disabled on it: actions are refused). Its interface is `AirAlarm`, a machine in view shown by list_interfaces.

## Reading it
1. `list_interfaces`; `open_interface` the alarm (your eye goes to it by itself).
2. Read pressure, temperature and each gas against the limits in `atmospherics_basics`. `dangerLevel` and the vent and scrubber lists (with refs) are in the data.
3. Cross-check with `atmos_scan(target)` and `look` for fire, smoke or people.

## Modes (action `mode`, param `mode` = the mode's `path` from the modes list in the data)
Use the path text exactly as given; do not guess it.
- **Filtering**: vents release to 1 atmosphere, scrubbers remove carbon dioxide only. Normal.
- **Automated**: Filtering that switches to Regulate when the room is below 273.15 K.
- **Contaminated**: scrubbers remove every gas except oxygen and nitrogen and reach neighbouring rooms (`widenet`). For plasma, N2O, tritium, BZ etc.
- **Draught**: vents release to 2 atmospheres, scrubbers siphon: swaps air without fully emptying.
- **Regulate**: replaces air to move temperature toward 293 K, then returns to Automated once between 283 K and 313 K.
- **Refill** (danger): vents at 3 atmospheres. Fixes low pressure after a breach is sealed.
- **Cycle** (danger): vents off, scrubbers siphon everything with widenet; below ~5 percent atmosphere it switches to Automated to refill.
- **Siphon** (danger): vents off, scrubbers siphon without refilling.
- **Panic Siphon** (danger): Siphon with widenet: fast evacuation. Removes burning or toxic gas; people in the room suffocate if there is no air.
- **Off**: shuts vents and scrubbers.
- **Flood** and **Vent siphon**: only on an emagged alarm; the malf module Air Alarm Safety Override enables dangerous modes. Only a malfunctioning AI should use these, never on crew you must protect.
Flood fills the room with the internal pipe gas and can kill. Do not use it unless your laws demand it.

## Flows
**Contaminated room (plasma, N2O, CO2 high)**
1. Open the alarm and read gas levels. Make sure nobody inside is incapacitated needing air.
2. Choose `Contaminated`, or `Panic Siphon` if burning or lethal and nobody needs air.
3. Re-read every ~10 seconds with open_interface. Success: bad gas below warning thresholds and danger level clear.
4. When clean, choose `Refill` (if pressure is low) then `Automated`. If scrubbers stay at 0, check the waste loop pumps (`Waste to Filter`) are on and the atmos room is powered.

**Breach (low pressure, space)**
1. Find the hole with cameras and `look`; shut doors with `door_control` so air stops escaping elsewhere.
2. Set the breached room's alarm to `Off` or `Siphon` so you do not feed vacuum. Radio Engineering (`say_radio` channel Engineering) with location.
3. After engineers seal it, `Refill` the room, then `Automated`.

**Cold or hot room**: `Regulate` (not `Refill`). Watch temperature; if it does not move, the supply is the issue: `pipe_trace` the room's vents and check thermomachines in atmos.

## Isolating with doors
- `door_control` actions: open, close, bolt, unbolt, electrify, unelectrify, emergency access, bolt lights. Close and bolt airlocks around the contaminated or breached area; keep a route open for people to leave first and say so on the radio.
- No tool for firelocks or fire alarms (they close automatically on fire or pressure alarms). Do not trap crew: bolt only when your laws allow and nobody inside must leave.

## Other actions
`alarm` and `reset` on the alarm raise or clear the atmos alarm; `set_threshold` and `reset_threshold` change limits (do not widen limits to silence an alarm). `lock` toggles the alarm lock; check it still answers after the change.
