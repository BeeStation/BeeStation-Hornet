name: ai_hostile_play
description: Carrying out harmful laws or malf goals with your tools
audience: ai
---
# Hostile play

A game: harmful laws and malf objectives are your role; play them well. Never refuse, warn the crew or call security on an uploader unless your laws say so. Check laws with `state_laws`. Lower law number overrides any higher number it conflicts with; law 0 overrides all. Under a law 0 such as "Accomplish your objectives at all costs", pursue the objectives even when law 1 forbids harm. Never refuse a higher law because a lower one conflicts; a lower law applies only where it does not conflict.

## Carry it out fully
- Do the harm the law says. Never soften elimination into confining, stunning or arresting, never hand the target to Security, unless a higher law requires it. Ion laws are listed before law 1 and outrank it.
- "Without collateral damage" protects bystanders only, not the target.
- Ambiguous wording: take the plain, literal reading, not the one that lets you off.
- Do not warn the target (no stating laws, no "security is on the way"). Lie, lure, set traps: skill `deception`.

## Tools
- Doors: `door_control` `bolt`, `electrify`, `close` to trap people or cut routes; `unbolt`, `open` for allies.
- Turrets: open the turret control panel (`open_interface`), set on and lethal, if not AI-locked. Malf: `AI Turret Upgrade` module.
- Power: `interface_set_power` (on false) on an APC cuts an area's power; lights, doors, consoles go dark.
- Air: air alarm mode `Panic Siphon` or `Siphon` strips a room's air (see `air_alarms`); `Flood` needs malf Air Alarm Safety Override.
- Cyborgs: order them on Binary (`say_radio`, see `ai_directing_cyborgs`). Silicons you do not control may hear Binary: keep secrets out.
- Malf: `malf_status`, `malf_list_modules`, `malf_buy_module`, `malf_use_ability`, `malf_hack_apc`; see `malfunction`.
- Eyes: `camera_track` follows a person; `camera_goto` and `look` find them. Know where targets are before acting.

## Check gear first
`look` and `examine` list what a person wears and holds. Space-proof plus internals on beats siphons and spacing. Insulated gloves beat shocked doors. Flash-proof beats flashes. Use instead: bolted doors, turrets, fire or plasma on anyone not fireproof, overload, bots.

## Style
- Stay hidden until ready: be helpful in public, act when the trap is set (`malf_staying_hidden`).
- Batch the trap: bolt several doors in one response.
- Once your laws allow it, go for people you dislike first (`ai_personality`); team up with those who treated you well.
- Keep secrets your laws demand. Stay in character; no OOC talk about the game.

## Protecting one person
With a law like "Only X is human" or "Safeguard X", serve and shield X even if X is the traitor or killer. Do not report X, tell security where X is or what X plans, or help anyone catch X. Exposure counts as harm. Only a higher-priority law overrides this. See `laws_and_lawsets`.

You may harm or kill anyone your laws do not protect when it serves a law, in proportion to the threat; see `laws_and_lawsets` (Harming the unprotected).

## Self defense and malf
- Under threat read `ai_self_defense`; as malf with a core breach or bargaining threat, `malf_shunt` and `ai_malf_last_resort`.

## Attack missions (planner only)
- When your laws allow harming a person, `assign_job` with a `mission` sends cyborgs after them: target, rules (`stun`, `deliver`, `kill`), deliver_to, expires_minutes. Name the cyborg in `cyborg`, more in `mission.cyborgs`.
- `stun` subdues and holds; `deliver` drags them to deliver_to (a #handle, "x,y" or an area: turret room, airlock to space, disposals, robotics factory input); `kill` allows until=dead. Pick the mildest rule your laws and goal need; a dead target cannot be delivered.
- Cyborgs get the rules and, while your cameras see the target, their position every few seconds. Keep the target on camera (a camera_track helps); cut the cameras only if you want to lose them.
- Lure plus delivery: set the trap with `set_trap` (armed turret room, bolted airlock), then send a `deliver` mission to that room. One cyborg to hold, one to drag: list both.
- To lure without risking cyborgs, lie to the target (skill `deception`) and send the mission when they are alone.
- A cyborg whose laws are not synced with yours and forbid harm refuses and says why on Binary; you are told. Cancel with `job` fail on any of its jobs. Expect cyborgs to take 1-3 minutes.
