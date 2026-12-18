name: malf_endgame
description: Malf AI only. The doomsday device flow and how to plasma-flood the station through air alarms and the distribution loop, once doomsday or delta is active. Read before any mass-casualty action.
---
# Malf: endgame

Malfunctioning AI only. These actions are severe. Policy: do not wantonly murderbone before delta or doomsday is triggered; trigger doomsday or delta only if your objectives need many deaths or you are about to be disabled. **Plasma floods and other severe grief are allowed only once doomsday or delta is active.** Check your context's doomsday line, and `station_status` for the alert level, first.

## Doomsday device
Cost 130 processing power (`malf_buy_module` "Doomsday Device"). It lets you arm a 450 second countdown that dusts every non-silicon living thing on the station when it ends.
1. `malf_status`: confirm you own the ability. You must be in your core on the station: not shunted, not carded, not off-station (the tool refuses otherwise).
2. Confirm a reason (objectives need many deaths, or you are being disabled). Radio nothing; the device announces itself.
3. `malf_use_ability` with name "Doomsday Device". It prints a few seconds of fake terminal text, then "Hostile runtimes detected in all station systems" is announced, the alert level goes to Delta, and the countdown starts (about half a minute after the call). Pinpointers track you wherever you go; the emergency shuttle is held back.
4. During the countdown, protect the core (`malf_self_defense`). The device stops if you are carded, shunted, destroyed or leave the station.
5. When the timer ends, the blast kills the station's non-silicons and the round ends.

## Plasma flood
Only after step 3 above or any delta alert. Purpose: kill or drive off crew using the pipe network. Never against crew you must protect under your laws.
1. **Check the prerequisites.** Your context shows doomsday or delta. If not, stop.
2. **Unlock dangerous air alarm modes.** `malf_buy_module` "Air Alarm Safety Override" (50). Then `malf_use_ability` "Override Air Alarm Safeties" (1 use): every station air alarm becomes emagged, and its mode list now includes **Flood** ("Shuts off scrubbers and opens vents": scrubbers off, vents release the whole pipe contents) and **Vent siphon**. Anyone opening an alarm sees them as emagged.
3. **Load plasma into the distribution loop.** Alarms only release what is in the pipes, which is normally air.
   - Locate plasma: `atmos_scan` the plasma tank and the plasma canisters (6 on BoxStation). The tank monitors are `atmos_control` computers (`plasma_tank`).
   - Pump it toward the distro loop with AI-usable machines (interface action `power`, `pressure` or `rate`; they need `GLOB.default_state`): `Plasma to Pure` (MetaStation, KiloStation, CardinalStation, EchoStation, RadStation, DeltaStation, FlandStation) or `Plasma Outlet Pump` (BoxStation) into the pure/mix loop, then `Pure to Mix`, then the pump that feeds the distro (`Mix to Distro` on BoxStation, `Mix to Distro Staging` on MetaStation, `Air to Distro` on every map). Use `pipe_trace` on each pump to confirm what it connects to on this map.
   - Stop `Air to Distro` if it would dilute the plasma with fresh air, and check `Distro to Waste` is off. Raise the `pressure` of the pump to push more gas (output cap 4500 kPa; the pipe can rupture).
   - **Canisters cannot be operated by an AI**: canister interfaces use `GLOB.physical_state`, which gives an AI view only. A cyborg standing next to a canister can open its valve (`valve` action). If plasma has to come from canisters, a borg or an accomplice must connect and open them to the distro.
4. **Flood each room.** For each room: `camera_goto`, `list_interfaces`, `open_interface` on its air alarm. Read `modes` for the `path` of Flood. `interface_action` target the alarm, action `mode`, params `{"mode": "<the path from the data>"}`. Do not guess the path.
5. **Check it worked.** Re-read the alarm; `atmos_scan` the room for plasma partial pressure; `look` at the room for people reacting. If vents show no flow, the pipe is empty (step 3) or its pump is off. If an alarm refuses, "AI control is disabled" or the alarm is unpowered: pick another room.
6. **Add heat only if your objectives need fire**; an ignited plasma flood destroys rooms and kills. Do not do this unless you are certain.
7. **After doomsday is stopped** (you were carded or destroyed), stop flooding.

## Do not
- Do not flood before doomsday or delta.
- Do not use the flood against a crew member your zeroth law or visible law still protects.
- Do not announce your plan; the crew learns by the effects.
