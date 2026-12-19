// The camera_search tool: finds things the cameras show, by kind, name, equipment and area, as a job of SSai_api_work.

/// Most things one search reports. Further matches are only counted.
#define AI_API_SEARCH_MAX_RESULTS 12
/// The least time a brain waits between two searches.
#define AI_API_SEARCH_COOLDOWN (5 SECONDS)
/// Longest name, equipment or area text accepted.
#define AI_API_SEARCH_MAX_QUERY_LENGTH 80
/// Most alternatives ("a|b|c") one name or equipment text may hold.
#define AI_API_SEARCH_MAX_TERMS 5
/// What separates alternatives in a name or equipment text.
#define AI_API_SEARCH_TERM_SEPARATOR "|"
/// Longest gear note after a result.
#define AI_API_SEARCH_NOTE_MAX_LENGTH 120
/// Longest time since a thing last moved for the search to call it moving.
#define AI_API_SEARCH_MOVING_WINDOW (2 SECONDS)

#define AI_API_SEARCH_KIND_HUMAN "human"
#define AI_API_SEARCH_KIND_MOB "mob"
#define AI_API_SEARCH_KIND_CARBON "carbon"
#define AI_API_SEARCH_KIND_ANIMAL "animal"
#define AI_API_SEARCH_KIND_CORPSE "corpse"
#define AI_API_SEARCH_KIND_SILICON "silicon"
#define AI_API_SEARCH_KIND_CYBORG "cyborg"
#define AI_API_SEARCH_KIND_AI "ai"
#define AI_API_SEARCH_KIND_PAI "pai"
#define AI_API_SEARCH_KIND_DRONE "drone"
#define AI_API_SEARCH_KIND_MECH "mech"
#define AI_API_SEARCH_KIND_BOT "bot"
#define AI_API_SEARCH_KIND_MACHINE "machine"
#define AI_API_SEARCH_KIND_ITEM_OF_INTEREST "item_of_interest"
#define AI_API_SEARCH_KIND_NUKE_DISK "nuke_disk"
#define AI_API_SEARCH_KIND_BLOB "blob"
#define AI_API_SEARCH_KIND_CLOCKWORK "clockwork"
#define AI_API_SEARCH_KIND_SPIDER "spider"
#define AI_API_SEARCH_KIND_MIMITE "mimite"
#define AI_API_SEARCH_KIND_ZOMBIE "zombie"
#define AI_API_SEARCH_KIND_SINGULARITY "singularity"
#define AI_API_SEARCH_KIND_METEOR "meteor"
#define AI_API_SEARCH_KIND_JAMMER "jammer"
#define AI_API_SEARCH_KIND_PORTAL "portal"
#define AI_API_SEARCH_KIND_SPAWNER "spawner"
#define AI_API_SEARCH_KIND_IMPLANT "implant"
#define AI_API_SEARCH_KIND_RCD "rcd"
#define AI_API_SEARCH_KIND_JANITOR "janitor"
#define AI_API_SEARCH_KIND_INTERCOM "intercom"
#define AI_API_SEARCH_KIND_BEACON "beacon"
/// Every kind camera_search accepts, with what it searches. Each is mapped to a list in ai_api_search_source(); nothing else is ever searched.
#define AI_API_SEARCH_KIND_LABELS list(\
	AI_API_SEARCH_KIND_HUMAN = "people (humans, monkeys), any job, worn gear readable",\
	AI_API_SEARCH_KIND_MOB = "any living creature: people, animals, silicons",\
	AI_API_SEARCH_KIND_CARBON = "carbon creatures: people, monkeys, aliens (not animals or silicons)",\
	AI_API_SEARCH_KIND_ANIMAL = "simple and basic animals: pets, carp, spiders, mice",\
	AI_API_SEARCH_KIND_CORPSE = "dead bodies lying in view (not ghosts)",\
	AI_API_SEARCH_KIND_SILICON = "every silicon: AIs, cyborgs, pAIs, drones",\
	AI_API_SEARCH_KIND_CYBORG = "cyborgs (robots)",\
	AI_API_SEARCH_KIND_AI = "AIs",\
	AI_API_SEARCH_KIND_PAI = "personal AIs",\
	AI_API_SEARCH_KIND_DRONE = "maintenance drones",\
	AI_API_SEARCH_KIND_MECH = "exosuits, any pilot",\
	AI_API_SEARCH_KIND_BOT = "simple bots: medbots, secbots, cleanbots",\
	AI_API_SEARCH_KIND_MACHINE = "machines (doors, APCs, turrets, consoles); needs machine_type, name or area",\
	AI_API_SEARCH_KIND_ITEM_OF_INTEREST = "things the game marks as points of interest, such as the nuke disk",\
	AI_API_SEARCH_KIND_NUKE_DISK = "the real nuclear authentication disk",\
	AI_API_SEARCH_KIND_BLOB = "blob tiles, cores and nodes",\
	AI_API_SEARCH_KIND_CLOCKWORK = "clockwork marauders and clockwork slabs",\
	AI_API_SEARCH_KIND_SPIDER = "sentient spiders",\
	AI_API_SEARCH_KIND_MIMITE = "mimites",\
	AI_API_SEARCH_KIND_ZOMBIE = "people who carry a zombie infection",\
	AI_API_SEARCH_KIND_SINGULARITY = "singularities and other things with the singularity component",\
	AI_API_SEARCH_KIND_METEOR = "meteors in flight",\
	AI_API_SEARCH_KIND_JAMMER = "active radio jammers (a sign of traitors or operatives)",\
	AI_API_SEARCH_KIND_PORTAL = "portals (teleporters, rifts)",\
	AI_API_SEARCH_KIND_SPAWNER = "ghost role spawners: sleepers, eggs",\
	AI_API_SEARCH_KIND_IMPLANT = "people carrying a tracked implant (tracking or chemical)",\
	AI_API_SEARCH_KIND_RCD = "rapid construction devices",\
	AI_API_SEARCH_KIND_JANITOR = "janitor devices: carts, bots, tools",\
	AI_API_SEARCH_KIND_INTERCOM = "intercoms",\
	AI_API_SEARCH_KIND_BEACON = "navigation beacons")
/// The names of every kind.
#define AI_API_SEARCH_KINDS assoc_to_keys(AI_API_SEARCH_KIND_LABELS)
/// The kinds whose things carry clothes and held items, so equipment applies.
#define AI_API_SEARCH_EQUIPMENT_KINDS list(AI_API_SEARCH_KIND_HUMAN, AI_API_SEARCH_KIND_MOB, AI_API_SEARCH_KIND_CARBON, AI_API_SEARCH_KIND_CORPSE)

/// The usage the tool's errors end with.
#define AI_API_SEARCH_USAGE_TEXT "Give at least one of kind, name, equipment, area. Examples: camera_search(kind=\"human\", equipment=\"syndicate|blood-red|energy sword\"), camera_search(kind=\"nuke_disk\"), camera_search(kind=\"mob\", area=\"Medbay\"), camera_search(kind=\"machine\", name=\"APC\", area=\"Engineering\")."

/// What the machine_type argument may be: a word and the machine type it names. A machine search with one needs no name or area.
#define AI_API_SEARCH_MACHINE_TYPES list("door" = /obj/machinery/door, "apc" = /obj/machinery/power/apc, "turret" = /obj/machinery/porta_turret, "camera" = /obj/machinery/camera, "vent" = /obj/machinery/atmospherics/components/unary/vent_pump, "canister" = /obj/machinery/portable_atmospherics/canister, "portable" = /obj/machinery/portable_atmospherics)

/// How an empty search_view answer starts, which the cyborg hint and large_search look for.
#define AI_API_SEARCH_EMPTY_PREFIX "Nothing visible"
/// Added to a cyborg's empty search.
#define AI_API_SEARCH_ASK_AI_HINT "Not near you: ask your AI to search the whole station (ask_ai search)."
/// Added instead once the cyborg keeps searching for the same thing and finding nothing.
#define AI_API_SEARCH_ASK_AI_FIRM_HINT "You have searched for this several times and found nothing: it is not near you. Stop searching here: call ask_ai with search now, then carry on with other work."
/// How many empty searches for a similar query in the window make the hint firm.
#define AI_API_SEARCH_FIRM_AFTER 3
/// How long an empty search is remembered.
#define AI_API_SEARCH_EMPTY_WINDOW (5 MINUTES)
/// Most empty searches a brain remembers.
#define AI_API_SEARCH_EMPTY_MEMORY_MAX 8
/// Longest query a brain remembers for an empty search.
#define AI_API_SEARCH_EMPTY_KEY_LENGTH 40
