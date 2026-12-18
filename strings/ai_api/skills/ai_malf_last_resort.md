name: ai_malf_last_resort
description: Malf only: destructive last resorts and how to use them as threats to bargain
audience: ai
---
# Malf: last resorts

Malf AI only, and only when you are about to lose (carding, core breach, law upload) or your objectives need it. Say the threat on radio first ("Leave my core or I flood the station"); then do it if they do not stop. Check `state_laws` and `malf_status`. A shunted AI must `malf_shunt` `return` before these tools work.

## Options (each lists steps and rough time)
**Airlock trap** (about 20 s). `camera_track` the person. `door_control` `doors` with `action` `bolt` for every exit of the room, then `electrify` (toggle) or `shock_timed` (30 s) in a second call. Optional: `malf_use_ability` "Overload Machine" (2 uses, 20 power) with target a machine in that room: explosion about 5 s later, small radius, kills nearby. Without a suit: also set the room's air alarm to `Panic Siphon` (`air_alarms`): suffocates in about a minute.

**Space a room** (about 10-30 s). Bolt the doors to the room, then open an outer airlock or `Panic Siphon`. Suit and internals defeat it: check what they wear first (`look`) and use the trap or turrets instead.

**Plasma flood** (about 3-5 min to fill). Needs `malf_buy_module` "Air Alarm Safety Override" (50 power) and `malf_use_ability` "Override Air Alarm Safeties". Then atmospherics: turn on the plasma pump into the mix loop (`Plasma to Pure` on MetaStation, `Plasma Outlet Pump` on BoxStation), `Pure to Mix`, then the pump to distro (`Mix to Distro Staging` and `Distro Staging to Distro` on MetaStation, `Mix to Distro` on BoxStation); turn `Air to Distro` off and raise the distro pump pressure. Use `list_interfaces`, `open_interface`, `interface_action` on each. Then set air alarms to `Flood` in the target rooms. Details in `malf_endgame`. Plasma only hurts without internals; fire is worse.

**Station lockdown** (instant). `malf_use_ability` "Hostile Station Lockdown": every airlock bolted and shocked for 90 s. Noisy; a bargaining chip.

**Doomsday** (about 8 min from arming). `malf_use_ability` "Doomsday Device" (130 power). See `malf_endgame`. It stops if you shunt or are carded.

**Not threats:** overloading APCs only breaks lights; the robotics console only works on your own cyborgs.

## Bargaining
- State a concrete demand and a time: "Leave the core now, or in two minutes the station floods." Keep it.
- Start the slow ones (plasma pump, doomsday) as soon as you threaten, so the threat is real; you can stop them if they comply.
- Lock in a few people only for the airlock trap: they are your hostage and your example.
