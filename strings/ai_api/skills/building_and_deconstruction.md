name: building_and_deconstruction
description: Build, repair and take apart windows, grilles, walls, girders (engineering)
audience: cyborg
---
# Building, repairing and deconstructing (engineering cyborg)

Tools (cyborg_select_tool names): "integrated welding tool" (light it with cyborg_use_tool_self first), "automated screwdriver", "hydraulic wrench", "hydraulic crowbar", "powered wirecutters", RCD. Stacks: "iron", "glass", "reinforced glass", "iron rod". You carry no plasteel and no plasma glass.
Each step: cyborg_select_tool NAME, then cyborg_use_tool_on TARGET (a thing's name, or a direction or "here" for a tile; walls are tiles). Wait for each to finish before the next.

## Safety first
- Never open a wall or window to space or a vented room without a reason and your AI's or a human's go-ahead. Run cyborg_look and check the tiles beyond.
- A grille shocks if a cable lies under it, insulated or not. Cutting, unscrewing or rebuilding a grille can shock you. Check with cyborg_cable_scan first; if a cable ends under it, ask your AI to cut that power or pick another way.
- Make sure nobody stands on the tile or in the gap, and ask your AI before closing a corridor.
- If you feel a shock or your charge drops near a grille, stop and report.

## Grille
- Build: cyborg_build what=grille tiles="x,y" (2 iron rods), or select "iron rod" and use it on a broken grille (1 rod).
- Repair a broken grille: select "iron rod", cyborg_use_tool_on the grille (one rod rebuilds it).
- Deconstruct: "powered wirecutters" cuts it at once (shock risk). "automated screwdriver" only unfastens/fastens it to the floor. A window cannot sit on an unfastened grille.

## Window (plain, reinforced; plasma works like these)
- Build: cyborg_build what=window (2 glass) or reinforced_window (2 reinforced glass). It builds the window and screws it down. A reinforced window made by hand also needs a crowbar to lever it into the frame, then the screwdriver again.
- Plain deconstruct: "automated screwdriver" (unscrews from floor), then "hydraulic wrench" (takes it apart, returns the glass).
- Reinforced deconstruct, in order: "automated screwdriver" (unscrew from frame), "hydraulic crowbar" (pry out of frame), "automated screwdriver" (unscrew frame from floor), "hydraulic wrench" (disassemble, returns the glass).
- RCD: cyborg_deconstruct target "window" (or "grille") removes it in one step, only when ordered.
- Repair a cracked (not gone) window: light the welder (cyborg_use_tool_self), then cyborg_use_tool_on the window. "already in good condition" = nothing to fix.
- Shattered window, grille still there: RCD, cyborg_set_item_option "Grilles & Windows"; cyborg_item_options lists "Change Window Glass" (normal or reinforced; reinforced for outer hull) and "Change Window Size" (full tile or one side). cyborg_use_tool_on the "grille" builds the window anchored in place (reinforced costs more charge).
- No grille either: same RCD mode, cyborg_use_tool_on the floor tile (direction or "here") builds a grille first, then use it on the new "grille" for the window.

## Walls
- Dented wall: light the welder, cyborg_use_tool_on the wall direction (dents are cosmetic; this also restores strength).
- Girder with no wall: select "iron", cyborg_use_tool_on "girder" (2 sheets, a few seconds; it becomes a wall). "need 2 sheets": recharge (cyborg_recharge) or tell your AI.
- Bare plating where a wall was: RCD, cyborg_set_item_option "Floors & Walls", cyborg_use_tool_on the plating direction builds a wall (costs more charge than a floor). Check with cyborg_look that nobody stands in the gap.
- Deconstruct with the RCD: cyborg_deconstruct, target a direction (wall) or "girder"; only if your AI or laws call for it. Reinforced walls need an upgraded RCD; the tool says so.
- Plain wall deconstruct: welder on the wall tile, a few seconds; leaves a girder and 2 iron. Or cyborg_deconstruct with the RCD, target a direction.
- Reinforced wall deconstruct, each step in order, tool on the wall tile:
  1. "powered wirecutters" (cut the outer grille)
  2. "automated screwdriver" (unsecure support lines)
  3. welder (slice the metal cover)
  4. "hydraulic crowbar" (pry the cover off)
  5. "hydraulic wrench" (remove the anchor bolts)
  6. welder (slice the support rods)
  7. "hydraulic crowbar" (pry the sheath off): the wall becomes a girder.
  Each tool call must see the previous step finished. To undo, repeat the reverse steps: weld, wrench, crowbar, weld, screwdriver, cutters. The RCD cannot do a reinforced wall unless upgraded.
- Build a plain wall: cyborg_build what=wall tiles="x,y" (2 iron for the girder, 2 more for plating). By hand: "iron" on a girder (2 sheets).
- Build a reinforced wall by hand: girder, then 1 plasteel on it makes a reinforced girder, then 1 more plasteel makes the wall. You carry no plasteel: ask your AI for a human to bring it, or upgrade the RCD.
- RCD wall: cyborg_rcd action=wall target="x,y" on a floor. Floor first with action=floor on plating or space.

## Girder
- Build: cyborg_build what=girder tiles="x,y" (2 iron), or use "iron" on the tile and pick the girder recipe.
- Deconstruct: "hydraulic wrench" on the girder (unsecure; it becomes a displaced frame), then "automated screwdriver" on it (returns 2 iron). Or cyborg_deconstruct target "girder".
- Reinforced girder: "automated screwdriver" (unsecure struts), then "powered wirecutters" (returns the plasteel, leaves a plain girder).
- A girder or frame left in a corridor can be wrenched loose; wrench one only if it blocks the way.

## Tool-call shapes
- cyborg_select_tool {"item": "hydraulic wrench"}, then cyborg_use_tool_on {"target": "window"} or {"target": "north"}.
- cyborg_build {"what": "wall", "tiles": "120,88; 121,88"}.
- cyborg_deconstruct {"target": "grille"}; cyborg_rcd {"action": "deconstruct", "target": "east"}.
- "need N sheets" or "no stack": cyborg_recharge or ask your AI to send more material.
