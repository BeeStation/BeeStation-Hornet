name: efficient_tool_use
description: Fewer calls: batching, reminders, targeted search, memory
audience: both
---
# Efficient tool use (AI and cyborg)

Every call is paid for and its result stays in your history. The playtest used 158 requests in ten minutes, mostly on repeats.

## Batch
- Independent calls go in one response: several `search_view` queries, `pipe_trace` of both pumps, `atmos_scan` of two machines. Do not send them one per turn.
- Dependent calls must wait: you cannot open a door before the route check says which.

## Do not poll
- Do not re-check a reading every few seconds. Decide the check you need, then `set_reminder` (60 seconds or more) and end your turn. Events wake you anyway.
- Cyborg: never loop `cyborg_wait` or `cyborg_status` to see if a move finished. The task event tells you.
- Do not toggle a switch to see what happens. `interface_action` reports the state after the change. If a toggle seems to do nothing, read the result, then use its set-power option for an explicit on or off instead of toggling again.
- One change at a time with the numbers you expect, then one check. Changing pump pressures repeatedly without a reason made the last crystal worse.

## Search once
- One `search_view` with a good query and `range` beats many `camera_goto` and `camera_list` hops. Use `camera_list` with a tight `area_filter` once, then go to the camera you need.
- Use `large_search` (a cheap model reads the whole list and returns the best 10 for your `goal`) when a source has many items: a crowded area, a long crew list, any list a tool said it cut. It costs a little and takes a few seconds, so use the normal tool for small searches.
- Cyborg: things lying around or in lockers in your room or one within 10 tiles: `area_search` with `kind` (gas_tank, canister, tool, weapon, medical, cell, sheet, any...), optional `name` such as n2, and `containers` true for closed lockers and crates. Results arrive as an event with #handles and coordinates.
- Cyborg: `ask_ai` with `search` (what to find, plus `kind`) when `cyborg_search` or `large_search` finds nothing near you, or you do not know where a thing is. Your AI can search the whole station through its cameras and answers on Binary with coordinates. Ask once, then do other work; do not repeat the same search nearby. Items on the floor and in lockers are not shown by cameras: say what you need and the AI tells you where the nearest one is, or that none was seen.
- Prefer coordinates and `area_info`/`cyborg_list_areas` over guessing names.
- For multi-step procedures, call `supermatter_checklist` once and follow it, rather than rediscovering the steps.

## Remember
- Save map facts once with `memory` (camera names, where canisters and pumps are, which door is bolted, area coordinates) in a short file, and read it before searching again. Do not rewrite the whole file; add lines.
- Do not memorise things that change in seconds (pressures, temperatures).

## Keep results small
- Ask for what you need: use a `range`, a `kind` and a query instead of listing everything.
- Do not call `examine` on every item: search first, then examine the one that matters.
