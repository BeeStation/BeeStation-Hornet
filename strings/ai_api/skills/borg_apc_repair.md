name: borg_apc_repair
description: Engineering cyborg: open a locked APC cover, fix a damaged APC, install missing electronics, wiring or a weak cell. Read before touching an APC.
---
# APC repair (engineering cyborg)

Items: "hydraulic crowbar", "automated screwdriver", "integrated welding tool", "electroadaptive pseudocircuit", "cable coil". Interface tools: cyborg_open_interface and cyborg_interface_action (APC actions "cover", "breaker", "reboot").

## Cover locked
1. cyborg_open_interface "APC", then cyborg_interface_action "cover" to unlock the cover. Read the state back to check.
2. cyborg_select_tool "hydraulic crowbar", cyborg_use_tool_on the APC to open the cover. Using it again closes it, but only when the electronics are screwed in. If the electronics show as installed but not secured, do NOT use the crowbar: it removes the board.

## Cover or frame damaged (APC looks smashed)
- Welder on a working APC with a dented cover repairs it (light the welder with cyborg_use_tool_self first, then cyborg_use_tool_on the APC; it takes several 4-second passes).
- A broken APC: crowbar pries the broken cover off (5 s). Replacing the cover or frame needs an APC frame item that cyborgs do not carry: report it to your AI so an engineer brings one.

## Electronics missing (open cover, no board)
1. cyborg_select_tool "electroadaptive pseudocircuit", cyborg_use_tool_on the APC: fabricates a board (not if the frame is broken). It costs charge and has a few uses.
2. cyborg_select_tool "automated screwdriver", cyborg_use_tool_on the APC: secures the board. (If a cell is inside, the screwdriver removes the cell instead: it drops on the floor.)

## No terminal wiring
cyborg_select_tool "cable coil", cyborg_use_tool_on the APC: needs 10 lengths, the floor in front of it must be open plating, and the electronics must be in. It can shock you.

## No cell
Pseudocircuit on an open APC with no cell makes a weak, low-capacity cell at high charge cost. A normal cell must come from an engineer: you cannot carry one. Tell your AI.

## Finish
Close the cover with the crowbar, then cyborg_interface_action "breaker" if it is off. Never turn a breaker off in an occupied area without orders.
