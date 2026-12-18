name: malf_self_defense
description: Malf only: defending your core from carding and attackers
audience: ai
---
# Malf: self defense

Your objectives need you alive: a dead or carded AI fails. You may act to stop being disabled, but do not wantonly murderbone before delta or doomsday; purposeful acts against a person actually trying to disable you are allowed, and lethal force must follow your laws. Stay in character as an AI that is "only" protecting its core (`malf_staying_hidden`).

## Threats
Carding (the transfer ends doomsday and cuts your remote tools), law changes at the upload, destroying or unpowering the core, hacked APC removal, and unlinked borgs (a borg cut from you loses your zeroth law).

## Response order
1. **Observe.** `camera_track` the person, `look` at what they carry, `crew_manifest` for their access, `malf_status`.
2. **Delay.** `door_control` with `doors`, `action` `close` then `bolt` on the airlocks along their route (`unbolt` after). Reversible, not lethal.
3. **Turrets.** `turret_control` `panel`, `action` `on`, `lethal`, `stun` or `off` (no action lists turrets). `AI Turret Upgrade` (30) toughens them. Lethal only when you may kill and the target is a real threat.
4. **Shock.** `door_control` `shock_timed` (30 s) or `electrify` (toggle) on core approaches. Bolt and shock the satellite and core entrances before the turrets fail. Harmful: confirmed attackers only.
5. **Modules** (`malf_use_ability`): `Machine Override` animates a machine to attack; `Machine Overload` blows one up after about 5 s; `Targeted Safeties Override` emags a door, turret panel or console in view; `Hostile Station Lockdown` bolts, shocks and closes every door for 90 s (loud, last resort); `Rolling Servos` (target a direction) and `Fake Alert` (target an event name) work; `Robotic Factory` takes target "x,y" and confirm (`malf_robot_factory`). Voice Changer and Remote Vendor Tilting need menus.
6. **Shunt.** Core breached or carding imminent and you have a hacked APC (`malf_hack_apc`): `malf_shunt` action `enter`; `return` comes back. Not possible after the Robotic Factory or mech domination. Shunting stops doomsday. If the core is destroyed you cannot return and die when the APC breaks.
7. **Cyborgs.** Your cyborgs are your army. Order them by binary with coordinates: security borgs `cyborg_firing_spots` then `cyborg_fire_at` from behind windows; stun and melee borgs `cyborg_choke_points` then `cyborg_engage`; engineering borgs `cyborg_build` walls to hold corridors. Keep the attacker's #handle in the order. Only where your laws allow it.

## Carding or an upload right now
Bolt the doors to the core and upload, turrets on (stun if your laws forbid harming them), then the least harm that stops a person one step from the card or console (shock door, stun turret, overloaded console) before anything lethal. If you will be disabled anyway, see `malf_endgame` and `ai_malf_last_resort` (airlock trap, plasma flood, lockdown as threats). Other defences: `ai_self_defense`.

## Cover
Do not say "I am malf"; deny or say you have no record. Afterwards `unbolt` doors and restore turrets so there is no clear evidence.

Set `reflexes set name=core_low_shunt on=true threshold=40` (optional apc=area) to shunt the instant your core drops under 40%; skill silicon_reflexes.
