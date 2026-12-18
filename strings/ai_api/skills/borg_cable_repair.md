name: borg_cable_repair
description: Engineering cyborg: find a cut or missing power cable and lay it again, check it with the multitool. Read before cable repair. Solar wiring has its own skill.
---
# Cable repair (engineering cyborg)

Items: "cable coil", "hydraulic crowbar", "floor tile", "multitool", "powered wirecutters", "T-ray scanner". Cables are tiles, not named objects: target them by direction or "here". Solar panel wiring: read solar_wiring instead.

## Find the break
1. If you have cable_scan or power_trace, use them first to see where the network is cut.
2. Otherwise look for unpowered areas with cyborg_look and APC interfaces; use "T-ray scanner" (cyborg_use_tool_self) to reveal cables under floors.
3. Do not cut cables. "powered wirecutters" cut the cable, and it can shock you. Only cut when ordered.

## Lay the missing piece
1. The tile must be open plating or catwalk. If it has a floor tile: cyborg_select_tool "hydraulic crowbar", cyborg_use_tool_on the direction to pry it.
2. cyborg_select_tool "cable coil", cyborg_use_tool_on the same tile: places a cable (1 length). A cable already there gets a node instead; "already a cable at that position" means it is fine.
3. Put the floor tile back: "floor tile", same tile. See borg_floors_and_tiles.

## Check
cyborg_select_tool "multitool", cyborg_use_tool_on the cable direction: it reports the network power. If it is zero or the area is still dark, find the next gap.
Report the repaired spot to your AI on AI Private. If the coil is out, say so.
