name: malf_apc_hacking
description: Malf AI only. How to gain processing power by hacking APCs: which to pick, timing, risks, and the malf_hack_apc tool. Read when you need more processing power.
---
# Malf: hacking APCs

Malfunctioning AI only. Hacked APCs give processing power (the currency for modules) and are the main way to grow.

## What a hack gives and costs
- Takes 1 minute (timer in the code). While it runs you cannot do other things (the tool says so).
- Gain: +10 processing power for an APC, +20 if the APC is in a heads' quarters area (area type `heads_quarters`). The hacked APC becomes locked (its cover and interface locked), and you can shunt into it.
- The hack aborts if the APC is destroyed or its AI control is cut ("no longer responding") before the minute ends.
- If a hacked APC that is operating is broken later (`set_broken`), you lose 10 processing power (floor 0). Hacked APCs removed by a crowbar (board discarded) leave the gain you already got.

## Choosing APCs
1. List candidates with `camera_list` and `area_info`. `malf_hack_apc` only accepts APCs whose tile your cameras can see on the station z-level.
2. Prefer areas with no crew traffic: maintenance, storage, disposals, empty hallways, unused offices, solars rooms. Check with `camera_goto` and `look` that nobody is there.
3. Avoid the bridge, security, engineering and atmospherics: they have active crew, and engineers react to a flickering hacked APC. Heads' quarters give +20 but are watched; only do it when the head is away.
4. Avoid your own core's area APC: if it breaks, you lose power and can start to die.
5. Do not hack in view of players who can reach the APC and have a crowbar.

## Flow with `malf_hack_apc`
1. `malf_status` to see processing power and whether you are already hacking.
2. `camera_goto` to the chosen area. `look` to confirm it is empty and the APC exists.
3. Call `malf_hack_apc` with `area_name` (matched against the area name, a unique partial is enough).
   - Success text: "Hacking the ... APC. It finishes in about a minute."
   - Errors and fixes: "already hacking" (wait); "No single camera-visible station area ... matches" (use one of the suggested names); "broken" or "not responding to AI control" (pick another); "cannot be hacked by you right now" (already yours, or you are shunted).
4. Wait. Do nothing hostile and nothing that needs your eye. Radio and chat are fine.
5. When it finishes, the context shows more processing power (check `malf_status`). Failure ("Hack aborted") means pick another APC.
6. Hack one APC at a time. Space them out across the station, not a cluster.

## Risks
- The hacked APC flickers and is locked; engineers who open it find it disabled. Hacking many APCs in the same area is visible. See `malf_staying_hidden`.
- A crew member with a crowbar removing the board ends your control of that APC.
- Shunting into an APC removes your core's protection and stops an active doomsday device. Only shunt to survive (see `malf_self_defense`).

## Spending
Use `malf_list_modules` for costs, `malf_buy_module` to buy. Early good value: `Enhanced Surveillance` (30, to listen), `Reactivate Camera Network` (10), `Upgrade Camera Network` (35). Buy destructive modules only when your objectives need them.
