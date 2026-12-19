name: engineering_basics
description: Power, engines, atmos hazards, alarms, lockdowns
audience: both
---
# Engineering basics

## Staff and places
Chief Engineer, Station Engineers (power, repair, construction), Atmospheric Technicians (gas, pipes). Areas: Engineering, Engineering SMES, Atmospherics, Gravity Generator Room, Supermatter engine room (`engineering/supermatter`), Atmospherics Engine, Telecomms (`tcommsat`), Solars (fore/aft/port/starboard arrays), Construction Area, Technical Storage.

## Power
- Every room has an **APC** (area power controller) with a cell. If the area loses power, machines and lights die. APC access: `ACCESS_ENGINE_EQUIP`.
- **SMES** units store power from the engine and feed the grid. The **power monitoring console** lists grid usage and APCs.
- **Solars**, **turbines**, a **gravity generator**, and these engines exist in code: **supermatter** (crystal; grows hot and radioactive, can delaminate and explode or cause a tesla), **singularity** with emitters, field generators and containment, **tesla** energy ball with coils, **RBMK** fission reactor with fuel rods, **condensate decay reactor (CDR)**. Which engine a map has varies by map. To upgrade the supermatter loop see `supermatter_basics`.
- A "Grid Check" event briefly cuts power; electrical storms and malf blackouts also hit APCs.
- As an AI, losing power makes you run on backup, then shut down: tell engineering if your APC fails.

## Alarms you see
You get text lines like "--- Atmosphere alarm detected in X! (camera name)" and "has been cleared". Categories: **Atmosphere, Fire, Power, Camera, Burglar, Motion**. Treat unknown alarms as real until a camera shows otherwise.

## Atmospherics hazards
- Normal pressure is 101.3 kPa. Above 550 kPa (hazard) or below 20 kPa (hazard) harms people; 325 kPa high warns.
- Gases in the code: oxygen, nitrogen, plasma, water vapor, nitrous oxide (sleep), carbon dioxide, nitrium, tritium, BZ, pluoxium, hypernoblium. **Plasma is flammable and toxic**; fire exists above 100 C. Tritium and nitrium are volatile.
- A breach (hull hole, space exposure) vents air; firelocks close around fires and breaches. Air alarms show air state per room and can scrub or fill.
- Fire: extinguish, close doors, evacuate people from burning rooms (tell them by radio).
- Malf AIs can override air alarm safeties (see common_threats).

## Doors and lockdowns
- Airlocks can be bolted, opened or shocked per your laws and abilities; firelocks close automatically on fire or pressure alarms.
- External airlocks (`ACCESS_EXTERNAL_AIRLOCKS`) lead to space.
- Do not bolt people in without reason; a standard AI law set protects crew from harm.
