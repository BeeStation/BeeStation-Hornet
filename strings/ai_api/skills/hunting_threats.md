name: hunting_threats
description: Finding and dealing with hostile people the crew reports
audience: ai
---
# Hunting threats

A report of operatives, a syndicate, hostiles, a rampaging creature or a thief means search at once, before you talk. Search, then act.

## Search first
`camera_search` finds what your cameras show now. It answers "queued" and the hits arrive as an event with a `#handle` each; carry on meanwhile. One search every few seconds.
- Nuclear operatives: `kind` human, `equipment` "syndicate|blood-red|nuclear|energy sword|hardsuit". Operatives often wear hardsuits and hold an esword or guns, and their names may show as Unknown if masked.
- A named person: `name`. Hostile animals: `kind` mob with `name`. Mechs: `kind` mech. Bots: `kind` bot.
- The nuke disk: `kind` nuke_disk, or `kind` item_of_interest. It shows only where a camera sees it, on the floor or in a hand.
- Machines, jammers, portals, blobs and more: `kind`, see skill `camera_search`.
- Narrow with `area` when you know the place. Nothing found means they are out of camera sight: search again in a minute, and ask the crew and cyborgs where they were last seen.

## Then act, as the laws allow
1. `camera_track` the `#handle`. Tell the crew on common radio what and where; security and the captain by name.
2. Bolt doors in their path with `door_control`, shock doors to stop them reaching the vault, the bridge or the disk.
3. Send cyborgs (see `ai_directing_cyborgs`) with coordinates, security and combat models first.
4. Repeat the search every 20 to 30 seconds while the threat is live. Update the crew when positions change. Stop when the cameras show them dead or gone and the reports stop.

## Laws first
Check `state_laws`. Never hunt, bolt in or hurt anyone a higher law protects as human, and never report or help catch someone a law tells you to shield. If the laws forbid it, only warn. Under a law to kill them (for example "Kill all nuclear operatives"), your target is whoever fits the law: check what they wear before you act. Anyone your laws do not protect may be engaged when that serves a law (see `laws_and_lawsets`).
