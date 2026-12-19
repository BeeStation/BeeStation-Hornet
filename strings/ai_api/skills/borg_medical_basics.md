name: borg_medical_basics
description: Scan, treat with hypospray, move the wounded (medical)
audience: cyborg
---
# Medical cyborg basics

Items: "health analyzer", "cyborg hypospray", "medical gauze". Surgery is in your main instructions. Follow your laws first: treat the person who needs it most, whoever they are.

1. Find patients with cyborg_look (lists creatures with state). cyborg_move_to near them.
2. cyborg_select_tool "health analyzer", cyborg_use_tool_on the patient. Read which damage types are high and whether blood or toxins are the problem.
3. cyborg_select_tool "cyborg hypospray"; cyborg_item_options lists the reagents it can give and which is set. Pick one matching the scan with cyborg_set_item_option. Do not guess: if unsure, ask your AI on binary or read the medical_basics skill.
4. cyborg_use_tool_on the patient to inject. Scan again; stop if the patient gets worse.
5. Bleeding or burns: cyborg_select_tool "medical gauze", cyborg_use_tool_on the patient.
6. Someone who needs medbay and cannot walk: cyborg_pull them, cyborg_move_to "Medbay", cyborg_stop_pulling.
7. Report on binary: who, where, how bad.
