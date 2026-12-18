name: areas_and_navigation
description: How areas and cameras are named, the major station regions, how to find a place.
---
# Areas and navigation

## Naming
- Every room belongs to an **area**; code paths are `/area/station/<region>/<place>` and the **display name** is what alarms show ("Atmosphere alarm detected in Engineering"). Names are English, e.g. "Bridge", "Brig", "Cargo Bay", "Medbay Lobby".
- Cameras get a `c_tag`: either a custom name ("Teleporter Room", "Incinerator") or `<area name> #<n>` ("Command Hallway #2"). External cameras end with "(External)". Cameras are grouped by network (station, research, toxins test, and so on). Use the camera list and search by area word.
- Many maps exist (Box, Meta, Delta, Kilo, Cardinal, Echo, Flan, Rad); room positions differ, area names mostly match.

## Regions (area groups in `station.dm`)
- **Maintenance**: dark passageways named by location and size (Fore, Aft, Port, Starboard, Central; "Lesser", "Greater"; departmental e.g. Medbay Maintenance, Atmospherics Maintenance). Needs `ACCESS_MAINT_TUNNELS`. Hidden activity often happens here.
- **Hallway**: Primary hallways (fore, aft, port, starboard, central, upper) plus secondary (entry, exit/departure lounge, command, service, law, asteroid).
- **Command**: Bridge, Command Hallway, Meeting Room, Corporate Showroom, Heads' quarters and offices, Teleporter, Gateway, AI Upload and AI satellite.
- **Commons**: Dormitories, Cryopod Room, Locker Room, toilets, fitness, park, vacant rooms, commissaries.
- **Service**: Bar, Kitchen, Cafeteria, Hydroponics, Library, Chapel, Law Office, Janitor closet, Theater, Barbershop.
- **Engineering**: Main, Engine/Supermatter, SMES, Atmospherics, Gravity Generator, Break Room, Storage, Lobby, Transit Tube. Plus Construction, Solars, Telecomms (tcommsat), Server rooms.
- **Medical**, **Security** (Brig, Prison, Warden, Detective, Courtroom, Armory, Lockers, Checkpoints/posts), **Cargo**, **Science** (Lobby, Lab, Robotics, Xenobiology, Mixing, Server, Nanite, Exploration).
- **Space and shuttles**: the escape shuttle, arrivals, mining shuttle, labor shuttle are separate areas.

## Finding a place or person
1. Search the camera list by the room name or a keyword.
2. Use the crew monitor coordinates (if sensors are on) and match the position to an area.
3. Follow alarms: they include a camera link.
4. Departmental stations (cargo, medbay, engineering, science) have "Security Post - X" areas.
