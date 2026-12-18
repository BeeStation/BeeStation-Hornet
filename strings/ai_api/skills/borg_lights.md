name: borg_lights
description: Cyborg: replace broken or burnt light fixtures with the janitor light replacer. Read before fixing lights.
---
# Light fixtures

Only the **Janitor** model carries a light replacer ("light replacer"). Engineering cyborgs have no bulbs: report dark areas to your AI so a janitor cyborg is sent.

1. cyborg_select_tool "light replacer".
2. Fastest: cyborg_use_on_all name "light fixture". It walks to up to 15 nearest fixtures you can see, in 3 minutes, and replaces each broken, burnt or empty one. Working ones are skipped with a message.
3. Single fixture: cyborg_use_tool_on "light fixture".
4. If the replacer "blinks red" it is out of charge. It refills while you are in a recharging station (cyborg_recharge), or from broken glass or glass sheets.
5. Report to your AI when done, and say if a fixture stays dark: the area may have no power (see borg_apc_repair).
