name: borg_breach_and_fire
description: Extinguish fires, hold air, patch hull breaches (engineering)
audience: cyborg
---
# Fire and breaches (engineering cyborg)

Items: "fire extinguisher", "ATMOS holofan projector", "rapid-construction-device (RCD)". Fire and gas are not listed objects: target the burning tile by direction or "here". Law 1 first: do not seal people into a vacuum or fire.

## Look first
cyborg_look shows fire, plasma, open space. If crew are in danger or the area is big, tell your AI on binary first and work on the edge, not inside.

## Holofan (breach or fire door gap)
1. cyborg_select_tool "ATMOS holofan projector".
2. cyborg_use_tool_on the gap tile: places a see-through barrier at once, up to 6. Air does not pass it, people do.

## Put out a fire
1. cyborg_select_tool "fire extinguisher", cyborg_use_tool_self (starts with safety on; the message tells the state).
2. cyborg_use_tool_on the burning tile. Repeat until cyborg_look shows no fire. Burns hurt you: keep distance, check health with cyborg_status.

## Fire on the supermatter crystal
Same steps, but stand on a tile **next to** the crystal and spray its tile with cyborg_use_tool_on. Never walk into or touch it: it destroys what touches it. Leave if the AI orders it or the crystal is about to delaminate. See `supermatter_emergency`.

## Patch the breach
1. Holofan across the gap first.
2. cyborg_select_tool the RCD, cyborg_set_item_option "Floors & Walls".
3. cyborg_use_tool_on the space tile: builds plating. Do not click it again: that builds a wall.
4. If a wall is truly needed, cyborg_use_tool_on the plating again; see building_and_deconstruction.
5. Report to your AI when sealed. Holofans can stay until real repairs are done.
