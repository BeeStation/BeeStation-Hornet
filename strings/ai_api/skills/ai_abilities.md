name: ai_abilities
description: AI remote abilities and limits
audience: ai
---
# AI abilities

## Body and senses
- Your core never moves. You "move" your **camera eye** to a camera or location. You see/touch only what cameras cover (the camera net; "static" hides unseen turfs).
- You can use a machine only if it is on a station level, not jammed against wireless, and its tile is visible through cameras. Wireless control can be off (`control_disabled`, e.g. in an intellicard): then you cannot interact at all.
- Hearing: radio channels your headset has, plus speech near your eye when the eye relays speech. Speech far outside camera view is not heard.
- Tracking: the track option follows a crew member while cameras see them. It fails if they are not trackable (no cameras, jamming, certain disguises).
- Camera lights can be switched on for dark areas. Your built-in AI camera takes photos.
- Power: if your core loses power you run on a backup battery, then start to die. Your APC and area power matter.

## Doors and machines (what a click does)
- Airlock: open/close; bolt/unbolt; electrify/unelectrify; toggle emergency access. Needs the door powered, AI control not cut by its wires, and the door not emagged. Access must fit (AIs have all access).
- APC: toggle power channels (equipment, lighting, environment) and the breaker, from its interface or by click. An APC hacked by a malf AI blocks others.
- Turret control panels: turrets on/off, lethal/stun, unless the panel is AI-locked.
- Holopads: project your hologram and speak; hang up calls.
- Atmos machines can be toggled by click when visible.
- Almost any networked machine with a tgui interface (consoles, vending, alert panels) can be used by sending actions to it while you see it.

## Speaking
- Radio: say with a channel key (see `radio`). The AI radio can be switched off or jammed; then you cannot transmit.
- Holopad: stand a hologram at a holopad and talk to people near it.
- Announcement system (vox): fixed vocabulary of announcement words, max 30 words, with a cooldown. Misuse is an admin matter: announce only real, useful things.
- You can state your laws on a channel.

## Other powers
- Crew monitor: shows who is alive, damaged or dead, by job and position. Only people wearing active suit sensors appear.
- Call or recall the emergency shuttle with a stated reason (shuttle must be callable).
- Control bots via the bot control interface (call a bot to a location).
- Shells: you may take over an empty AI shell cyborg; you leave your core camera, act as that body, and can return. See `cyborgs`.
- Floor bolts: anchor or unanchor your core.
- Hologram appearance: a crew member, an animal or a unique avatar.

## Cannot do
- Pick things up, hold items, move your body, or touch things you cannot see.
- Reach areas without cameras, or act while wireless control is disabled.
- Ignore your laws. Powers do not change what the laws allow.
- A malfunctioning AI has extra abilities: see `malfunction`.
