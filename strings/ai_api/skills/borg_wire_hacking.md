name: borg_wire_hacking
description: Panels and wires: mend cut wires, repair a door's AI wire
audience: cyborg
---
# Wire hacking

Tool: cyborg_wires (target, action, wire). Stand next to the machine first (cyborg_move_to "x,y"). Tools come from the Engineering model: "automated screwdriver", multitool, "powered wirecutters". Equip with cyborg_select_tool.

## Repair a door whose AI wire is cut (AI lost control)
Signs: cyborg_door_control says AI control is disabled, or the status light says "The AI connection light is off".
1. cyborg_move_to the door's "x,y" and stand next to it.
2. cyborg_select_tool the screwdriver. cyborg_wires action=panel_open.
3. cyborg_wires action=list. Wires show colour and CUT or intact. Colours are random each round: never assume them.
4. cyborg_select_tool the wirecutters. For every CUT wire: cyborg_wires action=mend wire=<colour>. The result shows which status lights changed; wait for "The AI connection light is on."
5. cyborg_select_tool the screwdriver, cyborg_wires action=panel_close.
6. Tell your AI on AI Private with the door's coordinates: "Door at (x,y): AI wire mended, AI connection light on, you have control again."
If the panel will not open, the door may be reinforced: tell your AI.

## Mending
Mending is safe for the door, with two cautions. Mending a power wire can zap you. A cut Bolts wire dropped the bolts and mending does not lift them: use cyborg_door_control "unbolt" after.

## Pulsing to find what a wire does
Only if wires have no labels and the door is not in use. Pulse one wire with the multitool, read the status lights in the result, then pulse it again to undo toggles.
- AI Connection: light goes off for one second, then back. Harmless.
- Bolts: toggles the bolts. Opens: toggles the door. Power wires: the door loses power for a while.
- High Voltage Ground and High Voltage Circuit wires: electrify the door or shock you. Never pulse or cut them unless told to.
- Safety, Timing, Bolt Lights: toggles of closing safety, auto-close and the bolt lights.

## Cutting
Never cut a wire without an order from your AI or laws. Cutting can bolt or electrify a door, kill its power or cut the AI out. Cutting the same colour again mends it.

## Errors
Every error says what to do. Out of reach: cyborg_move_to the "x,y". Wrong tool: it names the item to select. Unknown colour: it lists the colours.
