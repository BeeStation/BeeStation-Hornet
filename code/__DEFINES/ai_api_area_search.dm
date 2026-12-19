// area_search: finds items by kind in one area. The kinds are fixed here; the model names a kind, never a type.

/// Most hits an area_search lists. Further hits are only counted.
#define AI_API_AREA_SEARCH_MAX_RESULTS 15
/// Most turfs an area_search walks. A bigger area is refused, so the model narrows to a room.
#define AI_API_AREA_SEARCH_MAX_TURFS 2000
/// Turfs an area_search looks at per run_step() call. Lower than the work default, as each turf's contents are looked at too.
#define AI_API_AREA_SEARCH_TURFS_PER_STEP 40
/// How far a cyborg may search from where it stands, in tiles: an area counts as next to it if any of its turfs is this near.
#define AI_API_AREA_SEARCH_BORG_RANGE 10
/// Longest name or area text the tool accepts.
#define AI_API_AREA_SEARCH_MAX_QUERY_LENGTH 60

#define AI_API_AREA_SEARCH_KIND_ANY "any"
#define AI_API_AREA_SEARCH_KIND_GAS_TANK "gas_tank"
#define AI_API_AREA_SEARCH_KIND_CANISTER "canister"
#define AI_API_AREA_SEARCH_KIND_TOOLBOX "toolbox"
#define AI_API_AREA_SEARCH_KIND_TOOL "tool"
#define AI_API_AREA_SEARCH_KIND_WEAPON "weapon"
#define AI_API_AREA_SEARCH_KIND_MEDICAL "medical"
#define AI_API_AREA_SEARCH_KIND_CELL "cell"
#define AI_API_AREA_SEARCH_KIND_SHEET "sheet"
#define AI_API_AREA_SEARCH_KIND_ID_CARD "id_card"
#define AI_API_AREA_SEARCH_KIND_FLASH "flash"
#define AI_API_AREA_SEARCH_KIND_RADIO "radio"

/// Each kind and the typepaths it covers (the thing or a subtype of one). Meanings are in skill camera_search.
#define AI_API_AREA_SEARCH_KIND_TYPES list(\
	AI_API_AREA_SEARCH_KIND_GAS_TANK = list(/obj/item/tank),\
	AI_API_AREA_SEARCH_KIND_CANISTER = list(/obj/machinery/portable_atmospherics/canister),\
	AI_API_AREA_SEARCH_KIND_TOOLBOX = list(/obj/item/storage/toolbox),\
	AI_API_AREA_SEARCH_KIND_TOOL = list(/obj/item/wrench, /obj/item/crowbar, /obj/item/weldingtool, /obj/item/screwdriver, /obj/item/wirecutters, /obj/item/multitool),\
	AI_API_AREA_SEARCH_KIND_WEAPON = list(/obj/item/gun, /obj/item/melee),\
	AI_API_AREA_SEARCH_KIND_MEDICAL = list(/obj/item/storage/firstaid, /obj/item/stack/medical, /obj/item/reagent_containers/applicator, /obj/item/reagent_containers/hypospray, /obj/item/reagent_containers/syringe),\
	AI_API_AREA_SEARCH_KIND_CELL = list(/obj/item/stock_parts/cell),\
	AI_API_AREA_SEARCH_KIND_SHEET = list(/obj/item/stack/sheet),\
	AI_API_AREA_SEARCH_KIND_ID_CARD = list(/obj/item/card/id),\
	AI_API_AREA_SEARCH_KIND_FLASH = list(/obj/item/assembly/flash),\
	AI_API_AREA_SEARCH_KIND_RADIO = list(/obj/item/radio),\
	AI_API_AREA_SEARCH_KIND_ANY = list(/obj),\
)

/// The kinds the model may name, in the order the tool lists them.
#define AI_API_AREA_SEARCH_KINDS assoc_to_keys(AI_API_AREA_SEARCH_KIND_TYPES)

/// What an area_search error says about how to call it.
#define AI_API_AREA_SEARCH_USAGE_TEXT "Usage: area_search(kind=\"gas_tank\", area=\"Atmospherics\", name=\"n2\", containers=true). kind is required; name and containers are optional."
