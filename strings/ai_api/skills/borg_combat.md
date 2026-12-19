name: borg_combat
description: Cyborg fighting: firing spots behind glass, choke points, walls, keeping people down
audience: cyborg
---
# Cyborg combat

Laws first: fight only where your laws and your AI allow it. cyborg_status shows your Weapons.

## Shoot from cover
- Lasers fly through windows, grilles and glass doors. People do not walk through them.
- cyborg_firing_spots (target = #handle, name or "x,y") lists tiles with a clear line, "behind glass" first. cyborg_move_to one, then cyborg_fire_at.
- Hold the spot and keep firing. If the target walks round to you, pick a new spot or fall back.

## Melee and stun borgs
- Stun arm, energy sword (switch on with cyborg_use_tool_self) and flash work only up close. Do not fight in the open.
- cyborg_choke_points (threat = target) lists one-tile corridors, away from the threat first. Stand in one so enemies come one at a time, then cyborg_engage.
- A flash does nothing to someone with flash protection; look shows "flash-proof". Use a stun arm or disabler on them, or shoot.

## Engineering borgs
- cyborg_build wall/girder/grille/window/reinforced_window/barricade/plating on up to 6 tiles "x,y; x,y". Wall off a corridor to stop attackers, or make windows to shoot through. Needs sheets and time; recharge refills them.
- cyborg_rcd(action wall/floor/airlock/deconstruct, target "x,y") with the RCD builds or removes cover next to you. cyborg_use_item takes any carried item out and uses it at once (no select first).
- It never builds on people or seals someone in. Any new task cancels it; what=stop cancels it.

## Together
- One borg blocks or stuns, another shoots from behind glass. Say it on binary, with coordinates.
- Low cell: stop and cyborg_recharge before you are caught empty.

## Subdue and deliver (malf, or when laws allow)
- cyborg_keep_down target: stays beside them and re-stuns before it wears off (stun arm, disabler or flash; method=sedate injects a sedative from the hypospray).
- With to="x,y" (for example the Robotic Factory's input tile) the same borg grabs them and drags them there, stunning on the way, then holds them. stop=true ends it.
- If the target is flash-proof and you have no other stun, ask a second borg with a stun arm or disabler to keep them down while you drag (cyborg_drag_to).
- It refuses to hit someone in crit or dead.

## Missions from your AI
- A mission is a job (job_new) that names a target and your rules. Read the rules: they are all you may do.
- stun: subdue and hold them. deliver: subdue, then cyborg_drag_to the place named. kill: your AI authorises killing that one person. Never hit anyone else.
- With 2 cyborgs on a deliver mission, the first holds the target down and the second waits out of the fight, then drags.
- Your AI sends mission_target events with the target's position (x,y), area and distance whenever its cameras see them. Go there with cyborg_move_to, then cyborg_engage or cyborg_fire_at. No event means the cameras do not see them: do not give up, wait or search near the last position.
- engage and fire_at stop at "down" (stunned, asleep, restrained, in crit). With a kill mission, pass until=dead to keep going until they are dead. Without a kill mission it is refused. Use a lethal setting for it.
- Deliver: once they are down, cyborg_drag_to them to the place in your job text. The game closes the job when they arrive.
- The game closes the job when the goal is met, the time runs out or your AI cancels it, and you get a job_closed event: stop then. If your own laws forbid it, say so on Binary and job fail.
