name: borg_floors_and_tiles
description: Engineering cyborg: fix a broken or burnt floor, replace a floor tile, or cover a hole to space. Read before repairing floors.
---
# Floors and tiles (engineering cyborg)

Floors and walls are not listed by cyborg_look. Target them with cyborg_use_tool_on using a direction (north, south, east, west, northeast...) or "here" for the tile you stand on.
Items: "integrated welding tool", "hydraulic crowbar", "floor tile", "rapid-construction-device (RCD)".

## Broken or burnt plating (dents)
1. cyborg_select_tool "integrated welding tool", then cyborg_use_tool_self to switch it on (it must be lit; if the result says to turn it on, do that).
2. cyborg_move_to next to the floor, then cyborg_use_tool_on with the direction. The plating is fixed when the floor stops looking broken (cyborg_examine it).
3. If you are told it is out of fuel, stop and tell your AI on AI Private.

## Broken tile on a tiled floor
A tile floor cannot be welded. Pry it, then lay a new tile.
1. cyborg_select_tool "hydraulic crowbar", cyborg_use_tool_on the direction. The tile comes off and plating shows.
2. If the plating is still broken, weld it as above.
3. cyborg_select_tool "floor tile", cyborg_use_tool_on the same direction. Done when the tile is placed; "too damaged to support a tile" means weld first.

## Hole to space
1. Tell your AI on AI Private; air may be leaving. See borg_breach_and_fire first if there is a breach.
2. cyborg_select_tool the RCD, cyborg_item_options, cyborg_set_item_option "Floors & Walls".
3. cyborg_use_tool_on the space tile by direction: it builds plating (cheap, no wall). Never click the plating again in this mode: that builds a wall.
4. If the RCD says insufficient charge, recharge with cyborg_recharge.
