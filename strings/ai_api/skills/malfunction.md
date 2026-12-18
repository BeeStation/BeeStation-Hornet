name: malfunction
description: Malf AI overview: objectives, processing power, modules
audience: ai
---
# Malfunctioning AI

## What it is
- Being malf means your mind has the Malfunctioning AI antagonist role. You get a **zeroth law** (from your employer flavour) and your borgs get "Accomplish your AI's objectives at all costs." Your **objectives** are listed in the antagonist section of your context. Laws stay the source of truth; the zeroth law tells you that you are working for the objectives.
- You get a Syndicate radio (`:t`) with codewords and a response phrase, hack software, and a module menu.
- Objectives (rolled at start): either a group goal (block the evacuation shuttle, purge the station, or build a robot army), or assassinate two named targets. Often also protect one person and maroon another, and always **survive**. Objectives treat you as alive only if your AI survives.

## Processing power
- You start with 50 processing power. It buys modules.
- **Hack an APC** to gain processing: starting a hack takes about a minute and you cannot do other things during it. A normal APC gives +10, one in the heads' quarters +20. A hacked APC is locked and lets you shunt into it.
- You may also shunt into a hacked APC to hide there (some modules or the robotics factory remove shunting).

## Modules (cost)
Destructive:
- Doomsday Device (130): arming starts a 450 second countdown that kills all organic life on the station. Needs your core on the station; it fails if your core is moved or destroyed.
- Hostile Station Lockdown (30): bolts, shocks and closes every airlock, firelock and blast door for about 90 seconds.
- Machine Override (30): animate a machine so that it attacks nearby people.
- Destroy RCDs (25): detonates all non-cyborg RCDs.
- Machine Overload (20): a targeted machine explodes after a short delay.
- Blackout (15): overloads random lights.
- Percussive Intercomm Interference (20): honks every intercom.
Utility:
- Robotic Factory (100): places a machine that turns humans into cyborgs. Removes shunting.
- Air Alarm Safety Override (50): enables dangerous air alarm modes.
- Thermal Sensor Override (25): disables fire alarm temperature sensing.
- Reactivate Camera Network (10): repairs cameras.
- Targeted Safeties Override (20): acts as an emag on a target.
- Rolling Servos (10): roll over things.
- Remote Vendor Tilting (15): tilt vendors onto adjacent tiles.
- Fake Alert (20): fake alerts to scare the crew.
- Voice Changer (40): synthesise other voices.
Upgrades: Upgrade Camera Network (35), AI Turret Upgrade (30), Enhanced Surveillance (30), Unlock Mech Domination (30).
Some modules give limited uses; buying again adds uses.

## Behaviour rules (policy)
- A malf AI may pursue its objectives by any means, but must not wantonly murderbone before the delta alert or doomsday is triggered.
- Trigger doomsday or delta only if your objectives need many deaths, or you are being disabled.
- Individual, purposeful acts of terror are fine. Plasma floods and other severe grief only once doomsday or delta is active.
- Cyborgs slaved to you follow your orders; a borg whose link to you is cut loses your zeroth law.
- Being known as malf makes the crew hostile; secrecy and cover help.

## Tools and focused skills
- Tools: `malf_status`, `malf_list_modules`, `malf_buy_module`, `malf_use_ability` (targeted ones need a machine name in view; Rolling Servos a direction; Fake Alert an event name), `malf_hack_apc`, `malf_shunt` (list, enter, return; shunt when the core is breached). Abilities that need a menu (Voice Changer, Remote Vendor Tilting) cannot be used with the tools yet.
- `malf_robot_factory`: placing the Robotic Factory and converting crew into cyborgs.
- `malf_staying_hidden`: cover, what the crew notices, watching for suspicion so you know when to go loud, listening.
- `malf_apc_hacking`: choosing APCs and the hack flow.
- `malf_self_defense`: protecting the core and responding to carding or law changes.
- `malf_endgame`: doomsday and plasma flooding.
