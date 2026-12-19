name: solar_wiring
description: Solar arrays: wiring, tracking, finding broken links
audience: both
---
# Solar wiring and setup

For an AI (tools below without `cyborg_` prefix) and an engineering cyborg (with it). Read-only network tools: `power_trace`, `cable_scan`, `solar_status` (cyborg: `cyborg_power_trace`, `cyborg_cable_scan`, `cyborg_solar_status`).

## How the network works (from the code)
- Cables join their four neighbours if colour matches or either is omni (the engineering cyborg's coil is omni: joins any colour). A cable joins a machine only if it has a **power node**: an end piece (at most one link), or a cable given a node by using coil on it again.
- Panels, trackers, the console, SMES and generators join the net of the node cable on their own tile. An APC joins through its terminal.
- A solar array is a separate net until its cable is joined to the station's. Panels make up to 1500 W in full sun with plain glass (2, 3 or 4 times with titanium, plasma or plastitanium glass). The console only sees panels linked to it; links form only when someone presses `refresh` (or at roundstart, see below).
- Cables under floor tiles are hidden from your scan. Exposed plating and catwalks (solar arrays, maintenance) show.

## Where the arrays are
Consoles sit in solar maintenance rooms on a cable tile; panels and trackers are outside in the array. Counts are from the map files.
- BoxStation: four consoles (Port Bow, Port Quarter, Starboard Bow, Starboard Quarter Solar Control), about 346 panels, 4 trackers.
- CardinalStation: four consoles (Port Quarter in the Port Bow Solar Maintenance room, Port Quarter, Starboard Bow, Starboard Quarter); 240 panels, 4 trackers.
- DeltaStation2: four consoles (Port Bow, Port Quarter, Starboard Bow, Starboard Quarter); 240 panels, 4 trackers.
- FlandStation: four consoles (Port, Port Bow, Port Quarter, Starboard Bow; no Starboard Quarter); about 504 panels, 4 trackers.
- KiloStation: four consoles (Port Quarter in the Port Bow Solar Maintenance room, Port Quarter, Starboard Quarter, Starboard Bow); 240 panels. Two of the four trackers stand on near-station tiles outside the array areas.
- MetaStation: four consoles (Port Bow, Port Quarter, Starboard Bow, Starboard Quarter); about 244 panels, 4 trackers.
- RadStation: four unnamed "solar panel control" consoles: Port Bow Solar Array, Port Quarter Solar Maintenance, Starboard Bow Solar Maintenance, one in the Atmospherics Engine room; 216 panels, 4 trackers.
- EchoStation and the debug maps have no solars.
Area names: "Port Bow Solar Maintenance", "Port Bow Solar Array", same for Port Quarter, Starboard Bow, Starboard Quarter.

Roundstart: the maps carry a helper on each console (all but one on RadStation) that, when the round starts with no station engineer, links the panels and turns on auto tracking. With an engineer present, **nothing is linked and tracking is off** until someone does step 1 of "Set up the console".

## Check the state first
1. AI: `look` with `target` set to the solar maintenance room. Cyborg: `cyborg_move_to` its area name.
2. `solar_status` (no name = nearest console). Read it:
   - "Linked: N panels, tracker yes" and Output above 0 with "reaches the main grid" in the problems: working.
   - "Linked: 0 panels": panels share the net but are unlinked ("press refresh"), or no panel is on this net (a break).
   - "does NOT reach the main grid": the array's cable is not joined to the station's; panels make power that goes nowhere.
3. `power_trace` on the console and on one panel (name from `search_view`, standing at the array). Compare net ids (A, B...): different ids = broken between them. "not on any power net" = no node under it.

## Set up the console (AI or cyborg)
Open the interface with `list_interfaces` / `open_interface` (cyborg: `cyborg_list_interfaces` / `cyborg_open_interface`), then `interface_action` (`cyborg_interface_action`) with the console's name:
1. `action` "refresh", no params: links every unlinked panel and the tracker on this net. Check `solar_status`: Linked N should rise.
2. `action` "tracking", `params` {"mode": 2} auto (follows the tracker; if no tracker is linked the console sets itself back to off), {"mode": 1} timed (adds the angle rate to the panel angle each time the sun moves), {"mode": 0} off.
3. Manual angle: `action` "azimuth", `params` {"value": degrees 0 to 360}. Timed rate: `action` "azimuth_rate", `params` {"value": number} (the code calls it degrees per minute). Params must be non-negative numbers: set a value, not a negative adjustment.
4. `solar_status` again: Tracking line and rising Output. Output 0 with panels linked at night or with panels facing away is normal for a while; "linked panels are shadowed or broken" is a fault.

## Find and fix a break (cyborg, engineering module)
Items come from `cyborg_status`; select with `cyborg_select_tool`: the coil is named like "omni-cable coil", plus "hydraulic crowbar", "hydraulic wrench", "powered wirecutters", "multitool", "T-ray scanner". Do not cut cables unless ordered: cutting can shock you.
1. At the array, `cyborg_cable_scan`. It lists nets, "On no net" machines, and loose ends (a cable end with nothing joined). Two loose ends facing each other with one empty tile between are a cut. A loose end beside a cable of another colour is a colour mismatch: a piece of omni cable between or on them joins both.
2. Get within one tile of the gap. Offsets are east,north from you; `cyborg_move_to` a visible machine near it, or "ai_eye" if your AI put its eye there, then scan again.
3. The gap tile must be plating or catwalk, not a floor tile. If it has a floor tile, pry it with the crowbar (`cyborg_use_tool_on` with the direction word) and replace it after.
4. `cyborg_select_tool` the coil, then `cyborg_use_tool_on` with the direction word of the gap tile ("north", "east", "southwest" or "here"). One coil piece per tile is used up. On a tile that already has your colour of cable, coil adds a node instead; "already a cable at that position" means it already has one.
5. `cyborg_cable_scan` again. Success: loose ends gone and both sides share one net id. Then `cyborg_solar_status`.
6. A panel or the console listed "On no net" while cable runs under it: that cable is a middle piece, which has no node. From the next tile over, `cyborg_use_tool_on` with the direction of its tile and the coil selected adds the node (one piece of coil). Check with `cyborg_power_trace` on the machine.

## Build a panel or tracker (rare: arrays exist on the maps)
Needs a solar assembly (cargo's solar crate has 21, a console board and a tracker circuit; the engineering module has none). Order: cable end under the tile, anchor the assembly with a wrench on it (plating or catwalk, nothing dense on it), then 2 sheets of plain glass for a panel; a tracker needs the tracker circuit put into the assembly first, then the glass. Finish with "refresh" on the console. A crowbar takes a panel or tracker apart. Cyborgs cannot carry assemblies in a module; `cyborg_pull` can drag one.

## Usual faults
- Console shows 0 panels after round start: press refresh (step 1).
- Auto tracking will not stay on: no tracker linked. Check `solar_status` for "No tracker is linked"; press refresh; if it is on another net, find the break.
- Panels "On no net": no node cable under them, or a cut. Panels in the same row sharing a net id with a lone console but not linked: refresh.
- Net "separate from the main grid": cable to the station is cut or not joined. Trace from the maintenance room along the cable with `cable_scan` in stages.
- Console dead or unresponsive: its room's APC has no power; use `power_trace` on the APC.
- Broken panels (shards on the floor) need a crowbar, glass and a new anchoring; shadowed panels need whatever blocks the sun gone; space vines on a panel unlink it.

## Rules
- Follow your laws and the Silicon Policy. Fixing solars and doing engineering's orders is normal work; cutting power or breaking the array is only for a malf AI's objectives or when your laws require it.
- Tell your AI or the Engineering channel what you changed and the result of the last check.
