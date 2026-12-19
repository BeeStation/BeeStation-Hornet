name: borg_pipe_laying
description: Lay, wrench and swap pipes with the RPD (engineering)
audience: cyborg
---
# Laying pipes (engineering cyborg)

Items: "Rapid Pipe Dispenser (RPD)", "wrench". A pipe only counts once it is **placed, wrenched and joined at both ends**. Check every job with the trace tools at the end.

## Set the RPD first
Use **cyborg_rpd**; it equips the RPD for you. Look at it with action status.
1. **set** with `recipe` (a name from the RPD's list: "Pipe" for a smart pipe, "Manifold" or "4-Way Manifold" for splits, "Gas Pump", "Manual Valve", "Meter", and so on; a wrong name lists them), plus any of `direction`, `layer`, `color`. Disposal and transit pieces: `category` disposal or transit. A refused setting changes nothing.
2. **Layer**: 1 to 5, default **3**. Pipes on different layers never join. Match the layer of the pipes you are joining (cyborg_pipe_layout shows it). Layers 1 and 5 only take some pieces; the tool says so.
3. **Direction**: a straight pipe points along the line you build, so use north or east. A diagonal bends a pipe or flips a device. Smart pipes join whatever is next to them.
4. **wrench_mode** enabled true (the default): the RPD wrenches each piece down as it builds. Off, the piece lies loose and carries no gas.

## Build
cyborg_rpd action build with `target` the tile next to you (direction, "here" or "x,y"), one tile at a time. It takes a moment. Clicking an existing pipe builds on its tile, not over it: remove the old piece first. action destroy with a loose piece's name deletes it.

## Swap a pump or valve for a straight pipe
1. Turn the pump off first (interface_set_power or the AI): an on pump cannot be unwrenched. Close the loop around it if gas is pressurised.
2. Check pressure with cyborg_atmos_scan. Unwrenching a pipe more than about 2 atm above the room throws you into the wall: wait for it to fall, or work on a cold, empty loop.
3. cyborg_select_tool "wrench", cyborg_use_tool_on the pump or valve. A loose fitting drops.
4. cyborg_rpd set a straight "Pipe" in the same direction and layer, then cyborg_rpd build on the same tile (cyborg_rpd destroy deletes the loose fitting). Wrench mode lays it wrenched.
5. Do not do this to a pump that is the only thing holding gas back unless the AI told you to.

## cyborg_pipe_device: take out or bypass a pump, gate, valve, filter or mixer
Needs your wrench (and the RPD to replace), and you next to the device. **Call it with action "preview" first**: it gives the pressure on each side and what the change does.
- **remove**: unwrenches it. Its pipes are left open-ended: no flow between them, and no leak. Lay a pipe in the gap to rejoin them.
- **replace_with_pipe**: unwrenches it and lays a straight pipe on the same tile, layer and colour, so the pipenets really merge. A filter or mixer loses its side port (the preview says which end stays open).
- What a pump or gate removal does: the two pipenets share their gases; gas moves between them faster, and anything that cools one now cools the merged net. Good for speeding up the supermatter cooling loop, bad if one side must stay separate (waste vs. coolant).
- A filter: the gas is no longer filtered, the input spreads equally between both outputs. A mixer: the mix ratio is gone. A closed valve: the path opens for good. An open valve: no flow change, but it can't be shut again.
- **Turn a running pump off first** (the game refuses to unwrench it). The game throws you if a port with no pipe holds more than 2 atm above the room: equalise or vent first.
- **Gas to hold:** place holofans on every open tile around the device (cyborg_select_tool "ATMOS holofan projector", cyborg_use_tool_on each tile the error lists), then call again with contain true. The game's fling still happens above 2 atm: expect to be thrown.
- With contain true you get "Gas check" events every 20 seconds. Bring a portable scrubber onto the tile and turn it on. When "Air ... is clear" arrives, take the holofans down (use the projector on each fan, or use it on itself) and return the scrubber.

## Check the result
- cyborg_pipe_layout on the new pipe: no OPEN END, same layer as its neighbours.
- cyborg_pipe_trace on a device beyond the gap: both sides now report one network.
- cyborg_atmos_scan to see gas moving through it.

## Common mistakes
- **Open end**: a pipe with nothing on one side. Lay the next piece or cap it.
- **Wrong layer**: it looks joined but is not. Match layers.
- **Loose pipe**: wrench mode was off. cyborg_use_tool_on it with the "wrench".
- **Wrong direction** on a pump or valve piece: it joins nothing. Unwrench it and rebuild it facing the right way.
- Cutting a live loop open vents gas. Tell your AI first and keep out of fire and plasma.

For the supermatter loop and the upgraded layout see "Upgrading the setup" in `supermatter_basics`.
