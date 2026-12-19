name: supermatter_basics
description: Engine mechanics: integrity, gases, power, delamination
audience: both
---
# Supermatter basics (numbers from the code)

Every station map (Box, Meta, Kilo, Delta, Cardinal, Flan, Rad, Echo) has exactly one main crystal, `supermatter crystal` (a shard on some variants), in the area `Supermatter Engine` (Flan: `Supermatter Engine Room`), inside the airlocked `Supermatter Chamber`. Other skills: `supermatter_startup_*` (one per map group, see your skill index), `supermatter_monitoring`, `supermatter_emergency`. For pumps, filters and gas basics see `atmospherics_basics`.

## When to start it (the AI decides; cyborgs only follow orders)
The supermatter is dangerous: nobody starts or sets it up unprompted. The AI orders the startup only when station power is low and will not recover, and only after a human agrees. Ask on the Engineering channel, or Common if no engineer is on. A yes from an engineer or a command member counts, or from anyone if no engineers are on. Then order a cyborg with `assign_job`. A cyborg never starts it, or touches its vents, scrubbers, pumps or emitters, without that order. Without a yes, do not start it: keep checking the power and tell the planner if it worsens.

## Lasers and the loop (engineer know-how)
- **The default pipe layout supports only 1 emitter (laser) firing.** More than one adds power faster than the loop cools it, and the crystal delaminates easily. Run one emitter, never all.
- **Pumps on the cooling loop slow it.** See "Upgrading the setup" below.

## Upgrading the setup
Upgrading by replacing pipes is safe and allowed. Do it with an engineering cyborg (`borg_pipe_laying`), and keep the loop complete while you work.
- A cooler (the space cooling pipes or a thermomachine) cools all the gas in the pipenet it is on. So put it straight on the pipe, with no pumps or valves between it and the rest of that pipenet. That works much better than routing through pumps or valves.
- The upgraded setup has exactly two pipenets, split by the filter(s). Gas flows scrubbers, then filter, then vents.
  - **Pipenet 1:** scrubbers out, then the cooling (space cooling pipes or thermomachines), then the filter input. Cooling goes here, as straight pipe.
  - **Pipenet 2:** filter output, then the vents.
- Never join the scrubber pipenet to the vent pipenet directly, and never bypass the filter. A direct scrubber-to-vent link is a fault: find it with `pipe_trace` and `pipe_layout` and remove it.
- Check `supermatter_checklist` afterwards.

## Integrity and alerts
- Integrity % = 100 minus damage. The crystal delaminates when damage goes above 100 (integrity 0).
- Damage 5 or more (integrity 95% or less) is **warning**; 60 or more (40% or less) **danger**; 75 or more (25% or less) **emergency**.
- Warning and danger are announced on the Engineering radio channel about once a minute. At emergency, "CRYSTAL DELAMINATION IMMINENT" goes out on the Common channel, about every 30 seconds.
- At damage above 100 a **countdown** starts: 15 seconds (5 seconds if a sliver was cut off, see below). If integrity recovers above 0 during it, it stops ("Failsafe has been disengaged"). Then the crystal explodes.
- When it recovers quickly the crystal says "returning to safe operating parameters", on Common at most once per 6 minutes, otherwise on Engineering.

## What damages it (per crystal processing tick)
- **Heat**: gas temperature above the crystal's limit gives (temperature minus limit) / 24000, at most 0.15 a tick. The limit is 313.15 K (40 C) plus the gas heat resistance, times (1 + that resistance). Gas under 200 moles in the crystal's intake raises the limit (up to double at 100 moles or less), so an empty chamber is not hot-damaging.
- **Power**: internal energy above 5000 gives (energy minus 5000) / 40000, at most 0.1 a tick.
- **Moles**: more than 1800 moles in what the crystal absorbs gives (moles minus 1800) / 3200, at most 0.1 a tick. The crystal absorbs 15% of its tile's gas each tick (12.5% for a shard).
- **Space**: any open space tile touching the crystal tile gives energy x 0.000125 a tick (up to 1). A breach next to a powered crystal kills it fast.
- **Shots**: physical bullets add damage, but this never pushes it past emergency. Energy beams (emitters, lasers) add power instead.
- **Healing**: gas colder than the limit heals up to 0.1 a tick ((temperature minus limit) / 6000), but not while spaced.

## Power ("EER", internal energy)
- Emitter beams add power: each hit adds about 60 (beam damage 25, plus 5 from parts, times 2). Warm oxygen, plasma, CO2, water vapor, tritium and BZ also add power from heat; nitrogen, pluoxium and hypernoblium subtract from that gain.
- Power decays by itself, cubically below about 5,900 and linearly above. **CO2 stops this decay** (100% negation), so CO2 in the chamber lets power run away.
- At 5000 or more it zaps harder, spawns anomalies, damages itself and can delaminate as a tesla. 7000 and 9000 add more zaps; above 9000 zaps make machines explode. The monitor shows energy in eV units (5000 = 5 GeV).
- Zaps electrocute anyone nearby and are caught by tesla coils and grounding rods, which feed the grid. Stay out of the room.

## Gas effects (supermatter_gas.dm)
| Gas | Effect |
|---|---|
| Oxygen | power transmission +0.15, heat power gain. Also fuel for pluoxium |
| Nitrogen | waste heat x -2.5. Main coolant, no heat power |
| CO2 | waste +1, heat power gain, 100% power decay negation. Turns to pluoxium with oxygen |
| Plasma | waste heat +14, transmission +0.4. Very dangerous |
| Water vapor | waste +11, transmission -0.25 |
| Hypernoblium | waste -14, transmission +0.3, no heat power |
| Nitrous oxide | heat resistance +500% (a large share lets it run hot). No other effect |
| Tritium | waste +9, transmission +3 (big power). Dangerous |
| BZ | waste +4, transmission -0.2; above 40% it throws radiation particles |
| Pluoxium | waste -1.5, transmission -0.5 |
Waste gas out of the crystal is hot plasma and oxygen, scaled by its power and the waste multiplier.

## Delamination
Chosen in this order, with limits that fall once the crystal has run longer than 45 minutes (the thresholds are divided by minutes-since-first-powered / 45):
1. **Singularity**: absorbed moles at or above 1800 ("Critical coolant mass reached").
2. **Tesla**: internal energy above 5000 ("Charge inertia chain reaction").
3. **Explosion**: anything else.
All three irradiate every creature within 20 tiles and give hallucinations; on the main engine they also spawn anomalies.
- Explosion size: S = 35 x max(heat power gain, 0.205) x min(minutes since first power / 45, 2). Devastation range S/2, heavy S+2, light S+4. A fresh or nitrogen-cooled engine is small; a long-running oxygen/plasma engine reaches 17 devastation and about 37 heavy.
- The crystal also releases radiation within 8 tiles that grows as integrity falls; radiation shutters (id `engsm`, `smrad` on Cardinal) shield the chamber windows.
- A **sliver** can be cut with a supermatter scalpel (a traitor tool): it adds power, and the countdown becomes 5 seconds. When it happens the crystal announces that projected delamination time is far lower than expected and asks for a sabotage inspection: treat that as sabotage and tell security.
- Anything that touches the crystal is consumed and adds power and damage. Never touch it. Borgs may stand on an adjacent tile only to spray it (see `supermatter_emergency`).
