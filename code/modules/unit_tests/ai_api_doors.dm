/// Spawns a cyborg with an airlock and a firelock beside it for the door tool tests. A cyborg sees without cameras.
/datum/unit_test/ai_api_doors_base
	abstract_type = /datum/unit_test/ai_api_doors_base
	/// The cyborg the tools act as.
	var/mob/living/silicon/robot/cyborg
	/// The brain that plays it. The tools only read its pawn, so the AI brain type serves.
	var/datum/ai_api_brain/ai/brain
	/// A closed, powered airlock east of the cyborg.
	var/obj/machinery/door/airlock/airlock
	/// A closed, powered firelock north of the cyborg.
	var/obj/machinery/door/firedoor/firelock

/datum/unit_test/ai_api_doors_base/Run()
	cyborg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = cyborg
	airlock = allocate(/obj/machinery/door/airlock, get_step(run_loc_floor_bottom_left, EAST))
	firelock = allocate(/obj/machinery/door/firedoor, get_step(run_loc_floor_bottom_left, NORTH))
	airlock.machine_stat &= ~NOPOWER
	firelock.machine_stat &= ~NOPOWER

/datum/unit_test/ai_api_doors_base/Destroy()
	// The brain must not try to detach from a pawn it never attached to.
	brain?.pawn = null
	return ..()

/// Checks that a closed airlock opens when named by its coordinates, and the result gives them.
/datum/unit_test/ai_api_doors_base/airlock_by_coordinates

/datum/unit_test/ai_api_doors_base/airlock_by_coordinates/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/control/door_control/cyborg/tool = allocate(/datum/ai_api_tool/awareness/control/door_control/cyborg)
	var/coords = ai_api_coord_text(airlock)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("door" = copytext(coords, 2, -1), "action" = AI_API_DOOR_OPEN))
	TEST_ASSERT(!result.is_error, "door_control must open an airlock given by coordinates: [result.text]")
	TEST_ASSERT(!airlock.density, "The airlock must be open.")
	TEST_ASSERT(findtext(result.text, coords), "The result must give the door's coordinates: [result.text]")

/// Checks that a closed firelock opens through the AI click path.
/datum/unit_test/ai_api_doors_base/firelock_opens

/datum/unit_test/ai_api_doors_base/firelock_opens/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/control/firelock_control/cyborg/tool = allocate(/datum/ai_api_tool/awareness/control/firelock_control/cyborg)
	var/coords = ai_api_coord_text(firelock)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("firelock" = copytext(coords, 2, -1), "action" = AI_API_DOOR_OPEN))
	TEST_ASSERT(!result.is_error, "firelock_control must open a firelock: [result.text]")
	TEST_ASSERT(!firelock.density, "The firelock must be open.")
	TEST_ASSERT(findtext(result.text, coords), "The result must give the firelock's coordinates: [result.text]")

/// Checks that a refusal names its reason and a fix.
/datum/unit_test/ai_api_doors_base/refusal_names_reason

/datum/unit_test/ai_api_doors_base/refusal_names_reason/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/control/door_control/cyborg/tool = allocate(/datum/ai_api_tool/awareness/control/door_control/cyborg)
	airlock.welded = TRUE
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("door" = airlock.name, "action" = AI_API_DOOR_OPEN))
	TEST_ASSERT(result.is_error, "door_control must refuse a welded airlock.")
	TEST_ASSERT(findtext(result.text, "welded"), "The refusal must name the reason: [result.text]")
	TEST_ASSERT(findtext(result.text, ai_api_coord_text(airlock)), "The refusal must give the door's coordinates: [result.text]")
	TEST_ASSERT(airlock.density, "A refused airlock must stay closed.")

/// Checks that a cut AI control wire is refused with the cyborg wire repair as the fix.
/datum/unit_test/ai_api_doors_base/cut_ai_wire_refusal

/datum/unit_test/ai_api_doors_base/cut_ai_wire_refusal/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/control/door_control/cyborg/tool = allocate(/datum/ai_api_tool/awareness/control/door_control/cyborg)
	airlock.aiControlDisabled = 1
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("door" = ai_api_coord_text(airlock), "action" = AI_API_DOOR_OPEN))
	TEST_ASSERT(result.is_error, "door_control must refuse an airlock with a cut AI wire.")
	TEST_ASSERT(findtext(result.text, AI_API_DOOR_WIRE_TOOL), "The refusal must name the cyborg wire tool: [result.text]")

/// Checks that a coordinate with no door in view says how to use the tool.
/datum/unit_test/ai_api_doors_base/no_door_at_coordinates

/datum/unit_test/ai_api_doors_base/no_door_at_coordinates/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/control/firelock_control/cyborg/tool = allocate(/datum/ai_api_tool/awareness/control/firelock_control/cyborg)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("firelock" = "1,1", "action" = AI_API_DOOR_OPEN))
	TEST_ASSERT(result.is_error, "firelock_control must refuse coordinates with no firelock.")
	TEST_ASSERT(findtext(result.text, "x,y"), "The error must explain the coordinate format: [result.text]")
