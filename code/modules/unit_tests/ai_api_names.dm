/// A name as the game writes it: an \improper marker, an apostrophe and the room.
#define AI_API_NAMES_TEST_AREA_NAME "\improper Patients' Rooms"
/// The same name as a model types it.
#define AI_API_NAMES_TEST_AREA_TEXT "Patients' Rooms"
/// The name of the APC of that area, which the game writes with a marker too.
#define AI_API_NAMES_TEST_APC_NAME "\improper Patients' Rooms APC"
/// The machine id that ends a firelock's name.
#define AI_API_NAMES_TEST_ID "h4Pns"

/// Checks that display names lose the markers but keep the apostrophe, and that keys ignore case and spacing.
/datum/unit_test/ai_api_names_display

/datum/unit_test/ai_api_names_display/Run()
	TEST_ASSERT_EQUAL(ai_api_display_name(AI_API_NAMES_TEST_AREA_NAME), AI_API_NAMES_TEST_AREA_TEXT, "A display name must lose the \\improper marker and keep the apostrophe.")
	TEST_ASSERT_EQUAL(ai_api_display_name(AI_API_NAMES_TEST_APC_NAME), "[AI_API_NAMES_TEST_AREA_TEXT] APC", "An APC name must read as a player types it.")
	TEST_ASSERT_EQUAL(ai_api_display_name("Patients&#39; Rooms"), AI_API_NAMES_TEST_AREA_TEXT, "An html-encoded apostrophe must be decoded.")
	TEST_ASSERT_EQUAL(ai_api_display_name(null), "", "No name must give an empty display name.")
	TEST_ASSERT_EQUAL(ai_api_name_key("  PATIENTS'   Rooms "), "patients' rooms", "A key must ignore case and the spacing.")

/// Checks that a name with a marker matches the text typed for it, on both sides, and that exact beats prefix.
/datum/unit_test/ai_api_names_match

/datum/unit_test/ai_api_names_match/Run()
	var/list/names = list(AI_API_NAMES_TEST_APC_NAME, "\improper Patients' Rooms APC Storage", "Bridge APC")
	var/list/matches = ai_api_match_names(names, "[AI_API_NAMES_TEST_AREA_TEXT] APC")
	TEST_ASSERT_EQUAL(length(matches), 1, "The exact name typed without its marker must match alone, not with the longer name.")
	TEST_ASSERT_EQUAL(matches[1], AI_API_NAMES_TEST_APC_NAME, "The match must be the entry itself, so it still finds its thing.")
	matches = ai_api_match_names(names, AI_API_NAMES_TEST_APC_NAME)
	TEST_ASSERT_EQUAL(length(matches), 1, "A query that carries the marker must match too.")
	matches = ai_api_match_names(names, "patients' rooms")
	TEST_ASSERT_EQUAL(length(matches), 2, "A prefix must match every name that starts with it.")

/// Checks that the id that ends a machine name finds it, alone or after a wrong name, and that plain words do not.
/datum/unit_test/ai_api_names_short_id

/datum/unit_test/ai_api_names_short_id/Run()
	var/list/names = list("Hydroponics firelock [AI_API_NAMES_TEST_ID]", "Kitchen firelock dyMVy", "Cargo")
	var/list/matches = ai_api_match_names(names, AI_API_NAMES_TEST_ID)
	TEST_ASSERT_EQUAL(length(matches), 1, "The id alone must find the firelock.")
	TEST_ASSERT_EQUAL(matches[1], names[1], "The id alone must find the right firelock.")
	matches = ai_api_match_names(names, "Medbay Central firelock [AI_API_NAMES_TEST_ID]")
	TEST_ASSERT_EQUAL(length(matches), 1, "A wrong name that ends in the right id must still find the firelock.")
	TEST_ASSERT_EQUAL(length(ai_api_match_names(names, "Carga")), 0, "A plain word that is not a prefix must match nothing.")
	TEST_ASSERT(ai_api_is_short_id("NeP3h"), "An id with a digit must be recognised.")
	TEST_ASSERT(!ai_api_is_short_id("Cargo"), "A plain word must not be taken for an id.")
	TEST_ASSERT(!ai_api_is_short_id("h4Pnsx"), "A word of the wrong length must not be taken for an id.")

/// Checks that the labels of both scans are display names, so a name shown in a list is a name the tool takes.
/datum/unit_test/ai_api_names_labels

/datum/unit_test/ai_api_names_labels/Run()
	var/obj/item/pen/thing = allocate(/obj/item/pen, run_loc_floor_bottom_left)
	thing.name = AI_API_NAMES_TEST_APC_NAME
	var/datum/ai_api_scan/scan = allocate(/datum/ai_api_scan)
	var/list/labelled = scan.label(list(thing))
	TEST_ASSERT_EQUAL(labelled[1], "[AI_API_NAMES_TEST_AREA_TEXT] APC", "A scan label must be the display name.")
	var/datum/ai_api_tool/borg_action/status/tool = allocate(/datum/ai_api_tool/borg_action/status)
	labelled = tool.label(list(thing))
	TEST_ASSERT_EQUAL(labelled[1], "[AI_API_NAMES_TEST_AREA_TEXT] APC", "A cyborg label must be the display name.")
	TEST_ASSERT_EQUAL(length(tool.find_matches(assoc_to_keys(labelled), "[AI_API_NAMES_TEST_AREA_TEXT] APC")), 1, "The label must be found by the name typed for it.")
	var/datum/ai_api_tool/awareness/power/trace/trace_tool = allocate(/datum/ai_api_tool/awareness/power/trace)
	TEST_ASSERT_EQUAL(trace_tool.clean_name(AI_API_NAMES_TEST_APC_NAME), "[AI_API_NAMES_TEST_AREA_TEXT] APC", "A power name in a result must be the display name.")
	TEST_ASSERT_EQUAL(length(trace_tool.find_matches(list(AI_API_NAMES_TEST_APC_NAME), "[AI_API_NAMES_TEST_AREA_TEXT] APC")), 1, "power_trace must find a machine by the name it listed.")

/// Checks that area names match by display name, apostrophes included, with the loose fallback, and that close names are told from loose ones.
/datum/unit_test/ai_api_names_areas

/datum/unit_test/ai_api_names_areas/Run()
	var/list/names = list(ai_api_display_name(AI_API_NAMES_TEST_AREA_NAME), "Vacant Commissary", "Medbay Central", "Medbay Lobby")
	TEST_ASSERT_EQUAL(length(ai_api_best_area_name_matches(names, AI_API_NAMES_TEST_AREA_TEXT)), 1, "The exact area name must match.")
	TEST_ASSERT_EQUAL(length(ai_api_best_area_name_matches(list(AI_API_NAMES_TEST_AREA_NAME), AI_API_NAMES_TEST_AREA_TEXT)), 1, "A name with a marker must match the text typed for it.")
	TEST_ASSERT_EQUAL(length(ai_api_best_area_name_matches(names, "Patients")), 1, "The start of an area name must match.")
	TEST_ASSERT_EQUAL(length(ai_api_best_area_name_matches(names, "Commissary")), 1, "A word of an area name must match loosely.")
	TEST_ASSERT(ai_api_area_name_is_close("Medbay Central", "Medbay"), "A name that starts with the query is close.")
	TEST_ASSERT(ai_api_area_name_is_close(AI_API_NAMES_TEST_AREA_NAME, AI_API_NAMES_TEST_AREA_TEXT), "The exact name is close.")
	TEST_ASSERT(!ai_api_area_name_is_close("Vacant Commissary", "Commissary"), "A word in the middle of a name is not close.")

/// Checks that a real area whose name carries a marker is found by the plain name, as the eye and the area tools do.
/datum/unit_test/ai_api_names_real_area

/datum/unit_test/ai_api_names_real_area/Run()
	var/area/marked
	for(var/area/candidate as anything in get_sorted_areas())
		if(ai_api_display_name(candidate.name) != candidate.name && length(candidate.get_turfs_by_zlevel(run_loc_floor_bottom_left.z)))
			marked = candidate
			break
	if(!marked)
		return // The test map has no area with a marker on this level.
	var/list/found = ai_api_find_areas(ai_api_display_name(marked.name))
	TEST_ASSERT(marked in found, "[ai_api_display_name(marked.name)] must be found by the name a player types.")
	TEST_ASSERT(!isnull(ai_api_area_turf(ai_api_display_name(marked.name), run_loc_floor_bottom_left)), "An area with a marker must give a tile for its plain name.")

/// Checks that a name that is an area wins over things whose names only start with it, and an exact thing still wins over an area.
/datum/unit_test/ai_api_names_destination

/datum/unit_test/ai_api_names_destination/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/area/here = get_area(borg)
	var/area_name = ai_api_display_name(here.name)
	var/turf/east = get_step(borg, EAST)
	var/turf/north = get_step(borg, NORTH)
	var/obj/item/pen/first = allocate(/obj/item/pen, east)
	first.name = "[area_name] firelock [AI_API_NAMES_TEST_ID]"
	var/obj/item/pen/second = allocate(/obj/item/pen, north)
	second.name = "[area_name] firelock dyMVy"
	var/datum/ai_api_tool/borg_action/move_to/tool = allocate(/datum/ai_api_tool/borg_action/move_to)
	var/list/resolved = tool.resolve_destination(borg, area_name)
	TEST_ASSERT(!istype(resolved, /datum/ai_api_tool_result), "An area name must go to the area, not be ambiguous between firelocks that start with it.")
	TEST_ASSERT(istype(resolved[1], /turf), "An area name must resolve to a tile.")
	resolved = tool.resolve_destination(borg, AI_API_NAMES_TEST_ID)
	TEST_ASSERT(!istype(resolved, /datum/ai_api_tool_result), "The trailing id alone must find the firelock.")
	TEST_ASSERT_EQUAL(resolved[1], first, "The trailing id must find the firelock it ends.")

/// Checks that a cyborg's tile target accepts coordinates at any distance, and that its look has no target.
/datum/unit_test/ai_api_names_coordinate_target

/datum/unit_test/ai_api_names_coordinate_target/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/turf/far = locate(borg.x + 2, borg.y + 2, borg.z)
	var/datum/ai_api_tool/borg_action/use_tool_on/tool = allocate(/datum/ai_api_tool/borg_action/use_tool_on)
	var/list/resolved = tool.resolve_turf_target(borg, list("target" = "[far.x],[far.y]"))
	TEST_ASSERT(islist(resolved), "Coordinates must name a tile, adjacent or not.")
	TEST_ASSERT_EQUAL(resolved[1], far, "The coordinates must name that tile.")
	var/datum/ai_api_tool/awareness/sight/look/cyborg/look_tool = allocate(/datum/ai_api_tool/awareness/sight/look/cyborg)
	var/list/properties = look_tool.get_definition()["input_schema"]["properties"]
	TEST_ASSERT(isnull(properties["target"]), "A cyborg's look must not offer a target.")

/// Checks that supermatter_status takes an area name for the crystal: the only crystal, or the one in the area.
/datum/unit_test/ai_api_names_crystal_area

/datum/unit_test/ai_api_names_crystal_area/Run()
	var/obj/machinery/power/supermatter_crystal/crystal = allocate(/obj/machinery/power/supermatter_crystal, run_loc_floor_bottom_left)
	var/datum/ai_api_tool/awareness/engineering/supermatter_status/tool = allocate(/datum/ai_api_tool/awareness/engineering/supermatter_status)
	var/list/crystals = list("Crystal in somewhere" = crystal)
	TEST_ASSERT_EQUAL(length(tool.filter_crystals(crystals, "Zzz no such place")), 1, "The only crystal must answer to a name that matches nothing.")
	var/area/here = get_area(crystal)
	TEST_ASSERT_EQUAL(length(tool.filter_crystals(crystals, ai_api_display_name(here.name))), 1, "The crystal in the named area must be found.")
	crystals["Crystal in elsewhere"] = crystal
	TEST_ASSERT_EQUAL(length(tool.filter_crystals(crystals, "Zzz no such place")), 0, "With several crystals a name that matches nothing must give none.")

#undef AI_API_NAMES_TEST_AREA_NAME
#undef AI_API_NAMES_TEST_AREA_TEXT
#undef AI_API_NAMES_TEST_APC_NAME
#undef AI_API_NAMES_TEST_ID
