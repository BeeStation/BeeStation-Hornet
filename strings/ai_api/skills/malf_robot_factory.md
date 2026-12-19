name: malf_robot_factory
description: Malf only: the Robotic Factory, converting crew into cyborgs under your control
audience: ai
---
# Malf: Robotic Factory

Buy "Robotic Factory (Removes Shunting)" (100 power, `malf_buy_module`). It ends shunting for good, so decide first. Every human it converts becomes a cyborg slaved to you with your laws; if no player controls the new borg, you direct it (an event tells you).

## Placing it
`look` with `target` set to a quiet room (moves your eye) near your cyborgs, off busy halls and in camera view. `malf_use_ability` name "Place Robotics Factory", `target` "x,y" (the centre tile), `confirm` true. It needs three clear floor tiles in a row west to east. Errors say which tile is the problem.

## The loop (the machine works once per 60 s)
1. Pick a lone target: `watch` kind `person_area` or `person_seen` tells you when they are alone or on camera.
2. If more than one crewmate is near, cut comms first (below).
3. Send borgs (`ai_directing_cyborgs`, over Binary): `cyborg_keep_down` with `target` the person and `to` the factory input tile (east of the centre, x+1): one borg stuns and drags at once, and keeps them down. Stun is the main method. Sedation by a medical borg is a weak fallback: the standard hypospray has no sedative and morphine acts slowly.
4. They must be lying down and alive on the input tile: they pass west through the factory and come out a cyborg after a few seconds.
5. Restore comms soon after, so nobody notices a long outage.
6. A sleeper with a morphine or chloral vial keeps a victim asleep before the factory: `load` them with a cyborg, close it with `door`, then re-inject (skill `silicon_sleepers`). An awake person can walk out of a closed sleeper, so only asleep or stunned victims stay in.

## Comms off and on
Binary does not go through telecomms: you still speak to your cyborgs.
1. `look` with `target` Telecommunications (tcommsat), then `list_interfaces`.
2. `open_interface` the "telecommunication hub" (the relay for all radio), then `interface_action` action `toggle` (off). Toggling the "subspace broadcaster" machines does the same. Toggle again to restore.
3. Keep it off only for the conversion: seconds, not minutes.

## Cover
Radio down is a "telecomms glitch" or "power fluctuation". Say nothing about the missing person, or say they went to Maintenance. New cyborgs: have them act as ordinary borgs until you need them.
