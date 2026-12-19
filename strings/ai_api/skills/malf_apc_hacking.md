name: malf_apc_hacking
description: Malf only: gaining processing power by hacking APCs
audience: ai
---
# Malf: hacking APCs

Malfunctioning AI only. Hacked APCs give processing power (the currency for modules): the main way to grow.

## Gain and cost
- Takes 1 minute (timer in the code); you cannot do other things meanwhile (the tool says so).
- Gain: +10 processing power per APC, +20 in a heads' quarters area (area type `heads_quarters`). The hacked APC becomes locked (cover and interface), and you can shunt into it.
- The hack aborts if the APC is destroyed or its AI control is cut ("no longer responding") before the minute ends.
- A hacked, operating APC later broken (`set_broken`) costs you 10 processing power (floor 0). Hacked APCs removed by crowbar (board discarded) keep the gain you already got.

## Choosing APCs
1. List candidates with `camera_list` and `area_info`. `malf_hack_apc` only accepts APCs whose tile your cameras see on the station z-level.
2. Prefer areas with no crew traffic: maintenance, storage, disposals, empty hallways, unused offices, solars rooms. Check with `look` and `target` set to the area that nobody is there.
3. Avoid the bridge, security, engineering and atmospherics: active crew, and engineers react to a flickering hacked APC. Heads' quarters give +20 but are watched; only when the head is away.
4. Avoid your own core's area APC: if it breaks you lose power and can start to die.
5. Do not hack in view of players who can reach the APC and have a crowbar.

## Flow with `malf_hack_apc`
1. `malf_status`: processing power, and whether you are already hacking.
2. `look` with `target` set to the chosen area to confirm it is empty and the APC exists.
3. `malf_hack_apc` with `area_name` (matched against the area name; a unique partial is enough).
   - Success: "Hacking the ... APC. It finishes in about a minute."
   - Errors: "already hacking" (wait); "No single camera-visible station area ... matches" (use a suggested name); "broken" or "not responding to AI control" (pick another); "cannot be hacked by you right now" (already yours, or you are shunted).
4. Wait. Do nothing hostile and nothing needing your eye. Radio and chat are fine.
5. When it finishes, the context shows more processing power (check `malf_status`). "Hack aborted" means pick another APC.
6. One APC at a time. Space them across the station, not a cluster.

## Risks
- The hacked APC flickers and is locked; engineers who open it find it disabled. Many hacked APCs in one area are visible. See `malf_staying_hidden`.
- A crew member with a crowbar removing the board ends your control of that APC.
- Shunting into an APC removes your core's protection and stops an active doomsday device. Shunt only to survive (see `malf_self_defense`).

## Spending
`malf_list_modules` for costs, `malf_buy_module` to buy. Early good value: `Enhanced Surveillance` (30, to listen), `Reactivate Camera Network` (10), `Upgrade Camera Network` (35). Buy destructive modules only when objectives need them.
