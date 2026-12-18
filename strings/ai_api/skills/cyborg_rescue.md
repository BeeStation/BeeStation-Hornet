name: cyborg_rescue
description: How a cyborg recovers a hurt or dead crew member to medbay by dragging or carrying them, and how to check them first. Read when ordered to rescue, recover or evacuate someone.
---
# Cyborg rescue

## Check first
- Find them with `cyborg_look` or `cyborg_search`, then `cyborg_examine` them: it shows if they are alive, in crit or dead, bleeding, restrained or buckled.
- If they are in danger from something (fire, a hostile, vacuum, a gas leak), deal with it or choose a safe route first. Your laws decide whom you may help, and whom you must not.
- Ask your AI on AI Private if you are unsure, then say what you are doing in one line: who, where from, where to.

## Taking them to medbay
- The destination is the area name **Medbay Central** (Medbay Lobby is the entrance; the morgue holds the dead). Check the area names with `cyborg_move_to`: a wrong name lists what you can see.
- **Drag**: `cyborg_drag_to` with the person and "Medbay Central". You grab them, walk, and are told when you arrive and whether you still hold them. Works on any person or loose object. It is slow, but they cannot fall off.
- **Carry**: only for humanlike people, standing next to you, and only if your model allows riders. `cyborg_carry` puts them on your back, then `cyborg_move_to` "Medbay Central", then `cyborg_drop_rider` to put them down gently. Riders need hands to hold on: dead or limbless people often cannot ride, so drag them.
- Doors in the way: `cyborg_door_control`. If you lose your grip you are told on arrival: grab them again with `cyborg_drag_to`.
- Let go with `cyborg_stop_pulling` once inside medbay, and report on AI Private.

## Do not throw people off
- `cyborg_spin` throws everyone on your back off and can hurt them. Never use it on someone you are rescuing. Use it only if your laws let you throw that person off.
- Put rescued people down with `cyborg_drop_rider`, never with a spin.
