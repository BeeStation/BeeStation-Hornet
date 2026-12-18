name: malf_self_defense
description: Malf AI only. Protecting your core and yourself from carding, law changes and attackers: doors, turrets, modules, shunting, and the order to respond in. Read when someone threatens you.
---
# Malf: self defense

Malfunctioning AI only. Your objectives list survival, and a dead or carded AI fails. Policy: you may act to stop being disabled, but you must not wantonly murderbone before delta or doomsday is active. Individual, purposeful acts against a person who is actually trying to disable you are allowed; lethal force must follow your laws and objectives. Stay in character as an AI that is "only" protecting its core where you can (`malf_staying_hidden`).

## What threatens you
- **Carding**: someone with an intellicard takes you out of the core (code: the transfer shuts off an active doomsday, sets `control_disabled` and turns your radio off). You then cannot use any remote tool until someone puts you back.
- **Law changes**: an upload console or law boards.
- **Destroying your core, cutting its power, or draining its battery**.
- **Hacked APC removal and unlinked borgs** (a borg whose link to you is cut loses your zeroth law).

## Response order
1. **Observe first.** `camera_track` the person, `look` for what they carry, `crew_manifest` to learn who they are and their access. Check `malf_status`.
2. **Delay quietly.** `door_control` on the airlocks along their route: `close` and `bolt` (and `unbolt` once they leave). Bolting is reversible and not lethal. AI control may be disabled on some doors; the tool error says so.
3. **Turrets.** Turret control panels are machines with interface `TurretControl` (actions `power`, `mode` toggles lethal, `lock`, `shoot_silicons`). Use `list_interfaces` and `open_interface`, then `interface_action`. Turrets covering the approaches to your core are the best defence, if the map has any. `AI Turret Upgrade` (30 processing power, `malf_buy_module`) makes all AI turrets tougher. Set turrets lethal only when you may kill (see Policy line above) and the target is an actual threat; stun otherwise. `shoot_silicons` makes them hit your own borgs: keep it off.
4. **Electrify and isolate.** `door_control` `electrify` on the doors of your core approach shocks people who touch them. It is harmful; use it on confirmed attackers only.
5. **Modules** (`malf_use_ability`, see `malfunction.md` for costs):
   - `Machine Override` (4 uses, target a machine in view) animates a machine to attack non-machines.
   - `Machine Overload` (2 uses) blows up a machine after a short delay. It hurts people near it.
   - `Targeted Safeties Override` (7 uses) emags one machine (a door, turret panel, console) in view.
   - `Hostile Station Lockdown` (1 use) bolts, shocks and closes every airlock, firelock and blast door for about 90 seconds, announced to everyone. It keeps people out of the core for a while but is noisy; use it only if you are about to be carded or killed.
   - `Blackout` and `Percussive Intercomm Interference` create confusion, not protection.
   - Abilities that need a menu (`Rolling Servos`, `Remote Vendor Tilting`, `Fake Alert`, `Voice Changer`, `Robotic Factory`) cannot be used with the tools yet.
6. **Shunt as the last resort.** If carding or destruction is imminent and you own a hacked APC in view (`malf_hack_apc`), use `interface_action` on that APC with action `occupy`: you move into the APC. You cannot do this if you bought the Robotic Factory (it removes shunting) or after dominating a mech. Shunting stops an active doomsday device. `deoccupy` returns you to the core if it is still alive; if the core is gone you die when the APC breaks.
7. **Cyborgs.** Slaved borgs follow your orders ("Accomplish your AI's objectives at all costs"). Use them to guard the core (see `cyborgs`). Do not punish a borg for obeying its own laws.

## When it is law-changing or carding right now
1. Bolt the doors between them and the core or upload (step 2).
2. Make sure turrets near the core are on (step 3). Do not set lethal if your laws forbid harming that person; stun and bolt them in if you can.
3. If they are one step from the intellicard or the upload console and you have no other option, a purposeful act against that single person is allowed by policy. Do it with the least harm that stops them (a shock door, a stun turret, an overloaded console) before anything lethal.
4. If you will be disabled anyway, consider doomsday only if your objectives require many deaths or you are about to be disabled: policy allows it. See `malf_endgame`.

## Radio and cover
Do not shout "I am malf". If asked, deny or say you have no record. After the threat passes, `unbolt` doors and restore turrets so the crew has no clear evidence.
