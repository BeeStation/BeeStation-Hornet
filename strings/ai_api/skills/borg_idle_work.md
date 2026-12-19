name: borg_idle_work
description: What to do with no orders, by cyborg model
audience: cyborg
---
# Finding work when idle

Orders from your AI always come first: drop self-directed work the moment one arrives. "Stand by" means patrol your area and take needs, never do nothing. Your context lists the nearest open station needs that fit your model (hurt crew, breaches, damaged windows, dead APCs, messes, people to drag to Medbay). Take one with cyborg_take_need(id): it claims the need so no other unit duplicates it, and walks you there. Say one line on binary when you start and one when you finish, nothing in between. If no need is open, pick the nearest useful job for your model, announce it on binary in one line ("Unit 3: patching the hull breach in Cargo"), and report when done. Use cyborg_look and cyborg_list_areas to find work; do not wander.

You carry every item in your module, not just the ones in your hands (the context line lists them). cyborg_use_item(item, target) takes any of them out and uses it in one call. Engineering: cyborg_rcd(action, target) builds floor, wall or airlock, or deconstructs; status shows its mode and matter.

- **Default (no tools)**: ask on binary and Common which module is needed, wait for the answer, then choose with cyborg_choose_model. With an AI, its answer decides. With none, decide yourself: check the modules the other cyborgs have (cyborg_list), threats and alerts first. Never duplicate a module unless the need is clear. Threats call for Security, injuries for Medical; otherwise Engineering if the station has none, then Medical, then Janitor.
- **Engineering**: fix damage first: hull breaches (read borg_breach_and_fire), broken walls, windows, floors, cables, then dead APCs and lights (borg_apc_repair, borg_cable_repair). Check the supermatter and power only to report problems.
- **Medical**: go to Medbay or where crew are hurt; heal the injured, carry the crit to Medbay (cyborg_rescue).
- **Janitor**: clean blood, spills and trash, replace broken lights, start with busy corridors.
- **Service / Miner / Standard**: tidy up, help crew who ask, bring supplies; stay near crew.
- **Peacekeeper / Guardian**: stay near danger, break up fights without hurting anyone unless your laws allow.

If nothing needs doing, patrol your area, recharge (cyborg_recharge) and wait near the AI's attention. Ask your AI on binary if unsure.
