name: borg_airlock_repair
description: Repair, unbolt or pry a damaged airlock
audience: cyborg
---
# Airlock repair

Tools: cyborg_door_control (actions open, close, bolt, unbolt, electrify, unelectrify, toggle_emergency_access, toggle_lights), "integrated welding tool", "hydraulic crowbar", "automated screwdriver".

## Door will not open
1. cyborg_door_control "open". The result says why: bolted, welded, unpowered, no access, or AI control off.
2. Bolted: "unbolt", then "open". Do not unbolt a door bolted on purpose (lockdown, security, your AI's order).
3. Unpowered: cyborg_select_tool "hydraulic crowbar", cyborg_use_tool_on the door. Only works when the door has no power; a powered door resists.
4. Welded shut: unwelding needs a secondary click, which you cannot make. Tell your AI.

## Damaged door
1. Close it: cyborg_door_control "close".
2. cyborg_select_tool "integrated welding tool", cyborg_use_tool_self to light it, cyborg_use_tool_on the door. Repairs fully. "doesn't need repairing" means it is fine.

## Maintenance panel
"automated screwdriver" on the door opens or closes its panel. Do not touch wires, electronics or shielding unless ordered.

## Rules
Never electrify a door or trap a person inside unless your laws and your AI require it.
