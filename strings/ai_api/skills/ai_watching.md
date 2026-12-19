name: ai_watching
description: Watches: wake on an event instead of polling or reminders
audience: both
---
# Watching (AI and cyborg)

Prefer a watch to a reminder or repeated check. Set it, do other work or stop; you get one event when it happens, with the person's or door's #handle and place. Up to 10 watches, each lasting 1 to 30 minutes (default 10). A fired watch is gone; set it again if needed. Active watches are listed in your state.

`watch` with action start, kind, and these arguments (optional on all: `expires` in seconds instead of minutes, `note`, a reminder echoed in the event such as "bolt the door"):
- person_health: target, threshold (health %, default 50). Fires on death, crit or falling under it. Needs their suit sensors on (cyborg: in view). For the wounded you want to rescue and people you hunt.
- enter: target, area. One urgent event the moment they enter that area. Times a lure or trap.
- leave_view: target. Urgent event when they leave camera view (says where), then one when seen again. Start it while they are out of view to wait for them to appear.
- area_entered: area, except_silicons. Fires when someone you can see enters it. Put one on your core or satellite for intruder alerts, and on a room you guard.
- door_opened: target (airlock #handle). Fires when it opens or its bolts change. For a door you bolted or wait at.
- area_air: area, threshold (kPa, default 80, fires below) or gas plus threshold (share %, default 5, fires above), above to flip it. Needs a working air alarm. For a breach, fire or plasma leak you are fixing.
- apc_power: area, optional threshold (cell %). Fires when the area loses power, lights go out, or the cell runs low.
- person_down: target, recover. Fires when a visible person is stunned, knocked down, asleep, cuffed or in crit; with recover true, when they get up. Keeps a captive down.
- words: words = list of up to 5 words or phrases. Urgent event whenever someone you can hear says one as a whole word; names speaker and line; stays on. For "malf", "card the AI", or the word an ion law is about.
- item_carried: item (intellicard, law_module, upload_board, emag, gun, baton, energy_sword), target (optional person). Fires when someone you can see holds one.
- crew_manifest_change: fires when someone joins, leaves the manifest or changes job.
- supermatter_threshold: area (optional), metric integrity (default, below, default 80), temperature or power (above, threshold needed). Fires once when it crosses.
- borg_damaged: threshold (health %, default 50). AI only. Fires when one of your cyborgs is hurt.
- canister_or_pump_state: target (#handle of a pump, valve, filter or canister). Fires when it switches on or off or its setting or valve changes.

Errors say what was wrong and the usage. watch list shows your watches; watch cancel with id removes one.
Security level changes and emergency shuttle calls, recalls, docking and departure arrive as events on their own: do not watch for them. Cyborgs also tell you when they go idle: give them a job then.
