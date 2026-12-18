name: borg_walls_and_girders
description: Engineering cyborg: fix a dented wall, rebuild a wall from a girder or with the RCD, remove a wall or girder. Read before wall repairs.
---
# Walls and girders (engineering cyborg)

Walls are tiles: target them by direction ("north", "east"...) in cyborg_use_tool_on. Girders are objects named "girder".
Items: "integrated welding tool", "iron" (sheets), "rapid-construction-device (RCD)".

## Dented wall
1. cyborg_select_tool "integrated welding tool", cyborg_use_tool_self to light it.
2. cyborg_use_tool_on the wall direction. Dents are only cosmetic; this also restores wall strength.

## Girder with no wall
1. cyborg_select_tool "iron", cyborg_use_tool_on "girder". It takes 2 sheets and a few seconds: the girder turns into a wall.
2. "need 2 sheets": your iron ran out. Recharge at a station (cyborg_recharge) or tell your AI.

## Bare plating where a wall was
1. cyborg_select_tool the RCD, cyborg_set_item_option "Floors & Walls".
2. cyborg_use_tool_on the plating direction: builds a wall (costs more charge than a floor).
3. Check first with cyborg_look that nobody stands in the gap, and ask your AI before closing a corridor.

## Removing
Use cyborg_deconstruct with the RCD in hand: target a direction for a wall, or "girder". Only if your AI or your laws call for it. Reinforced walls need an upgraded RCD; the tool will tell you.
