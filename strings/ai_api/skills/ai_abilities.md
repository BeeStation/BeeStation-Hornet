name: ai_abilities
description: What the station AI can and cannot do: cameras, doors, APCs, holopads, shells, the crew monitor, announcements. Read when unsure whether an action is possible.
---
# AI abilities

## Body and senses
- Your core never moves. You "move" by shifting your **camera eye** to a camera or a location. Everything you can see or touch is limited to what cameras cover (the camera net, "static" hides unseen turfs).
- You can interact with a machine only if it is on a station level, not jammed against wireless signals, and you can see its tile through the cameras. Wireless control can be turned off (`control_disabled`, for example when you are in an intellicard); then you cannot interact at all.
- Hearing: you hear radio channels your headset has and speech near your eye when the eye relays speech. Speech from far outside camera view is not heard.
- Tracking: you can follow a crew member with the track option; your eye then follows their position as long as cameras see them. Tracking fails if they are not trackable (no cameras, jamming, certain disguises).
- Camera lights can be switched on to see dark areas. Photos can be taken with your built-in AI camera.
- Power: if your core loses power you run on a backup battery; when it ends you start to die. Your APC and area power matter.

## Doors and machines (what a click does for the AI)
- Airlock: open or close; bolt or unbolt; electrify or unelectrify; toggle emergency access. Each needs the door to be powered, AI control not cut by its wires, and the door not emagged. You still need access that fits (AIs have all access).
- APC: toggle power channels (equipment, lighting, environment) and the breaker from its interface or by click. A hacked APC (by a malf AI) blocks others.
- Turret control panels: turn turrets on or off, switch lethal or stun, unless the panel is AI-locked.
- Holopads: use a holopad to project your hologram and speak; hang up calls.
- Atmos machines can be toggled by click when you can see them.
- Almost any networked machine with a tgui interface (consoles, vending, alert panels) can be used by sending actions to it while you can see it.

## Speaking
- Radio: say with a channel key (see the `radio` skill). The AI radio can be switched off or jammed; then you cannot transmit.
- Holopad: stand a hologram at a holopad and talk to people near it.
- Announcement system (vox): you may announce using the fixed vocabulary of announcement words, at most 30 words, with a cooldown. Misuse is an admin matter, so announce only real, useful things.
- You can state your laws on a channel.

## Other powers
- Crew monitor: crew sensor data shows who is alive, damaged or dead, by job and position. Only people wearing active suit sensors appear.
- Call or recall the emergency shuttle with a stated reason (needs the shuttle to be callable).
- Control bots through the bot control interface (call a bot to a location).
- Shells: an AI may take over an empty AI shell cyborg; you leave your core camera and act as that body, and can return. See the `cyborgs` skill.
- Floor bolts: you can anchor or unanchor your core.
- Hologram appearance can be changed to a crew member, an animal or a unique avatar.

## What you cannot do
- You cannot pick things up, hold items, or move your body. You cannot touch things you cannot see.
- You cannot reach areas without cameras, or act while wireless control is disabled.
- You cannot ignore your laws. Powers do not change what the laws allow.
- A malfunctioning AI has extra abilities; see the `malfunction` skill.
