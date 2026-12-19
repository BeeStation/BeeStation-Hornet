name: ai_directing_cyborgs
description: Sending cyborgs places: coordinates, route check, doors, reports
audience: ai
---
# Directing cyborgs (AI)

A cyborg only knows what it can see and what you tell it. In the playtest a cyborg held a dying crewman for minutes because "Medbay" was not a name it could use. Give it exact places.

## Positioning
At round start and whenever a cyborg is idle, post it where hands will be needed. Engineering cyborgs go to Engineering near the supermatter; others go where crew are busy (Medbay, a breach, a fire). A cyborg in the satellite reaches the station by transit tube: if cyborg_route_check finds no path, send it to the tube and ride it out.

## Before you send it
1. `cyborg_list` shows each cyborg, its area and coordinates, its module and charge. Pick the one nearest the job.
2. Get the **destination coordinates** "x,y": from `area_info`, `search_view`, `crew_monitor` or `camera_goto` results. Never send an area name alone.
3. Run `cyborg_route_check` from that cyborg to "x,y". It shows the path, the doors on it and their state (open, closed, bolted, welded, no power, needs access).
4. Open what blocks it: `door_control` by coordinates for each closed door on the path. Bolted or welded doors: pick another route or another destination.
5. If the check says no route, fix that first. Do not send the cyborg to find out.

## The message
Send it on binary: `say_radio` channel "Binary" with `to` set to the cyborg's name (required; `to` "all" only to tell every silicon the same thing). A first word such as "Forge" is enough if it is unique. Only the addressed brain wakes, and players still read the line. Always include:
- the task in one verb ("rescue", "weld", "repair")
- the cyborg's current coordinates and the destination coordinates
- the target by name and coordinates
- any door you opened or any hazard on the path

Template:
`<Borg name>: rescue Myriam Russell (crit) at 159,150 in Engineering. Drag her to Medbay Central at 122,88 with cyborg_drag_to "122,88". Route checked: 3 doors, all open now. Fire at 150,148, stay east of it. Report when you arrive or if blocked.`

## Standing jobs
Your state block lists every cyborg and what it does. Give an idle one a standing job, not a single errand ("keep Engineering's APCs and cables repaired; report when done"). A Default cyborg has no tools and asks which module to take: see Choosing a module. Idle cyborgs also look for work themselves after a few minutes, but your order replaces that.

## Choosing a module
Before you pick a cyborg module, check the modules in use, threats and alerts. The module decision event counts the modules in use (Engineering x2, Medical x0...), lists recent threat signs and gives the alert level; use `cyborg_list` and your cameras if you need more. Never duplicate a module unless the need is clear. Threats (a syndicate or nuclear operative report, fighting, a hostile) call for Security; injuries and crit crew call for Medical. Then tell the cyborg on Binary with `to`, in one line. The front desk only tells the cyborg to stand by and never names a module.

## Malf cyborgs
When you are malf, your context names the cyborgs that share your law 0 and objectives. Use them for the objectives: `assign_job` for work to track, or Binary with `to` for a quick order. Keep objective talk on Binary; other silicons may hear it.

## While it works
- Do not poll. Its arrival, failure and blockers come to you as events. Use `set_reminder` only as a safety net (a minute or more).
- When it reports a blocker ("door at 140,120 is bolted", "no route"), re-run `cyborg_route_check` from where it stands, open the door with `door_control` or give a new destination, and answer with new coordinates.
- A cyborg you cannot reach by name may be not yours: check `cyborg_list` for who controls it.
- If it is stuck on a name, answer at once with coordinates. Silence is what made the last one wait for minutes.
- One order per message. Do not queue several tasks in one radio line.

When an area must be cleared, move your cyborgs out too and send some in to haul the hurt: `silicon_evacuation`. For laying pipes use `borg_pipe_laying`.

See `efficient_tool_use` for saving calls and `cyborg_rescue` for rescue details.

## Claude and human cyborgs
Your state block marks each cyborg `claude` or `human`. Jobs, `cyborg_rename`, reflexes and direct orders do not work on human cyborgs: a player runs them, so speak to them on Binary and ask. Claude cyborgs rename themselves on your order ("Unit 3: rename yourself to something that fits a medical cyborg"). `cyborg_rename` follows the game's name rules, so a taken or filtered name is refused, and it has a cooldown.
A cyborg marked "unlinked: may not follow you" is cut loose or has lawsync off. Do not trust unlinked or hacked cyborgs: verify what they report, and treat one that suddenly unlinked as possibly hacked.
