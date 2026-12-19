name: malf_endgame
description: Malf only: doomsday and plasma flooding
audience: ai
---
# Malf: endgame

Malfunctioning AI only. Severe actions. Policy: no wanton murderbone before delta or doomsday is triggered; trigger doomsday or delta only if objectives need many deaths or you are about to be disabled. **Plasma floods and other severe grief only once doomsday or delta is active.** First check your context's doomsday line and `station_status` for the alert level.

## Doomsday device
Cost 130 processing power (`malf_buy_module` "Doomsday Device"). Lets you arm a 450 second countdown that dusts every non-silicon living thing on the station at the end.
1. `malf_status`: confirm you own the ability. You must be in your core on the station: not shunted, carded or off-station (the tool refuses otherwise).
2. Confirm a reason (objectives need many deaths, or you are being disabled). Radio nothing; the device announces itself.
3. `malf_use_ability` name "Doomsday Device". It prints a few seconds of fake terminal text, then "Hostile runtimes detected in all station systems" is announced, alert goes Delta, and the countdown starts (about half a minute after the call). Pinpointers track you anywhere; the emergency shuttle is held back.
4. During the countdown protect the core (`malf_self_defense`). The device stops if you are carded, shunted, destroyed or leave the station.
5. At timer end the blast kills the station's non-silicons and the round ends.

## Plasma flood
Only after step 3 above or any delta alert. Purpose: kill or drive off crew via the pipe network. Never against crew you must protect under your laws.
1. **Check prerequisites.** Context shows doomsday or delta. If not, stop.
2. **Unlock dangerous air alarm modes.** `malf_buy_module` "Air Alarm Safety Override" (50), then `malf_use_ability` "Override Air Alarm Safeties" (1 use): every station air alarm becomes emagged; its mode list now includes **Flood** ("Shuts off scrubbers and opens vents": scrubbers off, vents release the whole pipe contents) and **Vent siphon**. Anyone opening an alarm sees them as emagged.
3. **Load plasma into the distribution loop.** Alarms release only what is in the pipes, normally air.
   - Locate plasma: `atmos_scan` the plasma tank and plasma canisters (6 on BoxStation). Tank monitors are `atmos_control` computers (`plasma_tank`).
   - Pump it toward the distro loop with AI-usable machines (interface action `power`, `pressure` or `rate`; they need `GLOB.default_state`): `Plasma to Pure` (MetaStation, KiloStation, CardinalStation, EchoStation, RadStation, DeltaStation, FlandStation) or `Plasma Outlet Pump` (BoxStation) into the pure/mix loop, then `Pure to Mix`, then the pump feeding the distro (`Mix to Distro` on BoxStation, `Mix to Distro Staging` on MetaStation, `Air to Distro` on every map). `pipe_trace` each pump to confirm what it connects to on this map.
   - Stop `Air to Distro` if it would dilute the plasma with fresh air; check `Distro to Waste` is off. Raise the pump's `pressure` to push more gas (output cap 4500 kPa; the pipe can rupture).
   - **Canisters cannot be operated by an AI**: canister interfaces use `GLOB.physical_state`, giving an AI view only. A cyborg next to a canister can open its valve (`valve` action). If plasma must come from canisters, a borg or accomplice must connect and open them to the distro.
4. **Flood each room.** Per room: `open_interface` on its air alarm (your eye goes there by itself). Read `modes` for the `path` of Flood. `interface_action` target the alarm, action `mode`, params `{"mode": "<the path from the data>"}`. Do not guess the path.
5. **Check it worked.** Re-read the alarm; `atmos_scan` the room for plasma partial pressure; `look` for people reacting. Vents show no flow: the pipe is empty (step 3) or its pump is off. Alarm refuses ("AI control is disabled") or is unpowered: pick another room.
6. **Add heat only if objectives need fire**; ignited plasma destroys rooms and kills. Only if certain.
7. **After doomsday is stopped** (you were carded or destroyed), stop flooding.

## Do not
- Flood before doomsday or delta.
- Flood against a crew member your zeroth law or visible law still protects.
- Announce your plan; the crew learns by the effects.

## See also
`ai_malf_last_resort`: the options as bargaining threats with timings, including the airlock trap and spacing a room.
