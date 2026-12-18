name: borg_windows_and_grilles
description: Engineering cyborg: repair a damaged window, rebuild a broken grille, replace a shattered window with the RCD. Read before window work.
---
# Windows and grilles (engineering cyborg)

Items: "integrated welding tool", "iron rod", "rapid-construction-device (RCD)". Objects are named "window", "reinforced window", "grille" (use cyborg_look).

## Damaged window (cracked, not gone)
1. cyborg_select_tool "integrated welding tool", cyborg_use_tool_self to light it.
2. cyborg_use_tool_on the window. "already in good condition" means nothing to fix.

## Broken grille
1. cyborg_select_tool "iron rod", cyborg_use_tool_on the grille: one rod rebuilds it.
2. A grille can shock if a cable lies under it. If you feel a shock or your charge drops, stop and report.

## Shattered window, grille still there
1. cyborg_select_tool the RCD, cyborg_set_item_option "Grilles & Windows".
2. cyborg_item_options lists "Change Window Glass" (normal or reinforced) and "Change Window Size" (full tile or one side); set them as the station needs. Use reinforced for outer hull windows.
3. cyborg_use_tool_on the "grille": it builds the window anchored in place. Costs more charge for reinforced.

## No grille either
Same RCD mode: cyborg_use_tool_on the floor tile (direction or "here") builds a grille first; then cyborg_use_tool_on the new "grille" for the window.

## Removing
cyborg_deconstruct with the RCD, target "window" or "grille", only when ordered.
