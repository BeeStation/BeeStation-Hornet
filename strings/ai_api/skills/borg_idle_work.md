name: borg_idle_work
description: What to do with no orders, by cyborg model
audience: cyborg
---
# Finding work when idle

Orders from your AI always come first: drop self-directed work the moment one arrives. Otherwise pick the nearest useful job for your model, announce it on binary in one line ("Unit 3: patching the hull breach in Cargo"), and report when done. Use cyborg_look and cyborg_list_areas to find work; do not wander.

- **Default (no tools)**: ask on binary and Common which module is needed, then choose with cyborg_choose_model. Engineering if the station has no engineering cyborg, else Medical, then Janitor.
- **Engineering**: fix damage first: hull breaches (read borg_breach_and_fire), broken walls, windows, floors, cables, then dead APCs and lights (borg_apc_repair, borg_cable_repair). Check the supermatter and power only to report problems.
- **Medical**: go to Medbay or where crew are hurt; heal the injured, carry the crit to Medbay (cyborg_rescue).
- **Janitor**: clean blood, spills and trash, replace broken lights, start with busy corridors.
- **Service / Miner / Standard**: tidy up, help crew who ask, bring supplies; stay near crew.
- **Peacekeeper / Guardian**: stay near danger, break up fights without hurting anyone unless your laws allow.

If nothing needs doing, recharge (cyborg_recharge) and wait near the AI's attention. Ask your AI on binary if unsure.
