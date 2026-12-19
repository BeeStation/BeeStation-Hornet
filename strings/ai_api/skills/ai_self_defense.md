name: ai_self_defense
description: Defend core and satellite: turrets, doors, cyborgs, secbots, shunting
audience: ai
---
# Self defense

When someone attacks, breaches or tries to card or upload on your core, defend it now and keep defending. Never go idle while a threat is near.

## What the laws allow
- Law 3 lets any AI protect itself, only inside laws 1 and 2 (no harming humans or letting them come to harm by it; obey orders unless they conflict). A lawful AI may bolt doors, set turrets to stun, call cyborgs and secbots, radio for help. Lethal turrets and shocked doors against humans need a law allowing it (law 0, humans defined as not human, or malf); against non-humans (xenos, animals, hostile mobs) they are fine.
- Check `state_laws` first. This skill is for non-malf AIs; a malf AI reads `malf_self_defense` first.

## Steps, in order
1. **See it.** `view_core`, `look`, `camera_track` the person. What do they carry? `watch` kind `area_entered` on the core and satellite areas wakes you when anyone walks in.
2. **Turrets.** `turret_control` with `panel` (name, "x,y" or #handle) and `action` `on`, `lethal` or `stun`; no action lists the panel's turrets. Do the core and satellite panels; lethal only if the laws allow (else stun).
3. **Doors.** `door_control` with `doors` (up to 12) and `action` `bolt` for every door between them and the core and the satellite entrances. `electrify` toggles a permanent shock, `shock_timed` shocks for 30 s: only where lethal force is allowed. Bolt and shock the satellite and core entrances before the turrets fail. Doors with AI control off cannot be reached; the error says which.
4. **Cyborgs.** `say_radio` on Binary with names, coordinates and a job (`ai_directing_cyborgs`). Your cyborgs are your army. Order them by binary with coordinates: security borgs `cyborg_firing_spots` then `cyborg_fire_at` from behind windows; stun and melee borgs `cyborg_choke_points` then `cyborg_engage`; engineering borgs `cyborg_build` walls to hold corridors. Keep the attacker's #handle in the order. Only where your laws allow it. Lasers pass through glass. Engineering cyborgs can also repair doors. Retreat to a charger when low.
5. **Secbots.** `bot_list`, then `bot_command` `summon` to the corridor (destination "x,y" or an area in view). `patrol_on` makes it arrest by itself. A bot cannot be aimed at one person: it picks its own targets. Malf or lethal case: `open_interface` on the bot and `interface_action` `hack` makes it attack everyone near it (not through `bot_command`).
6. **Radio.** Call security and command on Common or Security with where and who.
7. **Malf.** Read `malf_self_defense` (shunting `malf_shunt`, modules). Bargaining threats: `ai_malf_last_resort`.

## Keep going
Re-check every minute: `look` at the core, re-bolt forced or unbolted doors, re-arm turrets. Retry with other doors or turrets when one errors. Stop only when the threat is gone or dead.
