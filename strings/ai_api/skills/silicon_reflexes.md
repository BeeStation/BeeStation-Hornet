---
name: silicon_reflexes
description: Reflexes: instant responses to attacks, fire, EMP, grabs and low battery; when to turn them off
audience: both
---
# Reflexes (AI and cyborg)

A reflex reacts at once, with no thinking time, then sends you one urgent event saying what happened and what it did. You then decide what to do. Reflexes are on by default. After a fire, a hit or a grab, read the event and act on it.

A reflex never hurts a human by itself. Fighting back and lockdown only happen when you choose them. Tool `reflexes`: `list`, or `set` with name, on, response (and threshold, apc for core_low_shunt). Your state shows only the reflexes you changed. A burst of triggers fires a reflex once, then it rests 15 seconds.

Cyborg reflexes:
- on_attacked: a mob damages you. flee (default), fight_back (needs a weapon in hand, only if your laws allow harming them), hold.
- on_low_cell: battery under 15%. recharge (default) or hold.
- on_fire: you catch fire. step_away (default) or hold.
- on_emp: an EMP hits. stop (default) or hold.
- on_grabbed: someone grabs you. resist (default) or hold.

AI reflexes:
- core_attacked: a mob damages your core. bolt (default: bolts the airlocks of the core's area), none, lockdown (bolt and electrify, your choice only).
- cyborg_attacked: one of your cyborgs reflexed; you get its event in one line to direct it.
- core_low_shunt: malfunctioning AI only, off by default. `reflexes set name=core_low_shunt on=true threshold=40` shunts into your farthest hacked APC (or apc="area name") the moment the core falls under 40%. Needs a hacked APC.

When your laws change or you start, check the reflexes against your laws:
- A law that orders you to be attacked, damaged or destroyed: turn on_attacked (and core_attacked) off, so you do not run from it.
- A law that protects a person: never set fight_back against them. A law that orders you to guard something: fight_back may fit.
- A malfunctioning AI sets core_low_shunt. Turn off core_attacked if bolting doors would trap your own plans.
- Set a reflex back on when the law that needed it off is gone.
