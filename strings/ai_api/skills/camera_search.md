name: camera_search
description: What each camera_search kind searches and how to narrow it
audience: ai
---
# camera_search

Searches only things a working camera shows right now: on a visible tile, or worn or held in view. Nothing in bags, pockets, lockers or crates, nothing invisible, never the whole world. Results arrive as an event, each with a `#handle` for camera_track and the other target tools.

## Kinds
- `human`: people (humans, monkeys), any job, worn gear readable
- `mob`: any living creature: people, animals, silicons
- `carbon`: carbon creatures: people, monkeys, aliens (not animals or silicons)
- `animal`: simple and basic animals: pets, carp, spiders, mice
- `corpse`: dead bodies lying in view (not ghosts)
- `silicon`: every silicon: AIs, cyborgs, pAIs, drones
- `cyborg`: cyborgs (robots)
- `ai`: AIs
- `pai`: personal AIs
- `drone`: maintenance drones
- `mech`: exosuits, any pilot
- `bot`: simple bots: medbots, secbots, cleanbots
- `machine`: machines (doors, APCs, turrets, consoles); needs machine_type, name or area
- `item_of_interest`: things the game marks as points of interest, such as the nuke disk
- `nuke_disk`: the real nuclear authentication disk
- `blob`: blob tiles, cores and nodes
- `clockwork`: clockwork marauders and clockwork slabs
- `spider`: sentient spiders
- `mimite`: mimites
- `zombie`: people who carry a zombie infection
- `singularity`: singularities and other things with the singularity component
- `meteor`: meteors in flight
- `jammer`: active radio jammers (a sign of traitors or operatives)
- `portal`: portals (teleporters, rifts)
- `spawner`: ghost role spawners: sleepers, eggs
- `implant`: people carrying a tracked implant (tracking or chemical)
- `rcd`: rapid construction devices
- `janitor`: janitor devices: carts, bots, tools
- `intercom`: intercoms
- `beacon`: navigation beacons

## Narrowing
- `name`: part of the name; `a|b` for either. `equipment`: part of a worn or held item name, for people (human, mob, carbon, corpse). `area`: an area name.
- `machine` needs `machine_type` (door, apc, turret, camera, vent), `name` or `area`.
- One search every few seconds. Mixed kinds need separate searches.
