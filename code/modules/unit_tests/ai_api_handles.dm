/// The batch form of interface_set_power with a cyborg as the viewer, since the test map has no cameras for an AI.
/datum/ai_api_tool/awareness/interface/interface_set_power/cyborg_test
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."

/// Spawns a cyborg with an airlock and two pumps beside it for the handle tests. A cyborg sees without cameras.
/datum/unit_test/ai_api_handles_base
	abstract_type = /datum/unit_test/ai_api_handles_base
	/// The cyborg the tools act as.
	var/mob/living/silicon/robot/cyborg
	/// The brain that plays it. The tools only read its pawn and its handles, so the AI brain type serves.
	var/datum/ai_api_brain/ai/brain
	/// The handles of the brain.
	var/datum/ai_api_handle_table/table
	/// A closed, powered airlock east of the cyborg.
	var/obj/machinery/door/airlock/airlock
	/// A powered pump north of the cyborg, switched on.
	var/obj/machinery/atmospherics/components/binary/pump/pump
	/// A powered pump two tiles north of the cyborg, switched off.
	var/obj/machinery/atmospherics/components/binary/pump/second_pump

/datum/unit_test/ai_api_handles_base/Run()
	cyborg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = cyborg
	cyborg.ai_api_brain = brain // The tools find the handles through the mob's brain.
	table = brain.get_handles()
	airlock = allocate(/obj/machinery/door/airlock, get_step(run_loc_floor_bottom_left, EAST))
	airlock.machine_stat &= ~NOPOWER
	pump = allocate(/obj/machinery/atmospherics/components/binary/pump, get_step(run_loc_floor_bottom_left, NORTH))
	second_pump = allocate(/obj/machinery/atmospherics/components/binary/pump, get_step(get_step(run_loc_floor_bottom_left, NORTH), NORTH))
	for(var/obj/machinery/atmospherics/components/binary/pump/each_pump as anything in list(pump, second_pump))
		each_pump.set_machine_stat(each_pump.machine_stat & ~NOPOWER)
		each_pump.set_is_operational(TRUE)
		SSair.stop_processing_machine(each_pump) // No pipes are attached, so the pump must not run atmos.
	pump.on = TRUE
	second_pump.on = FALSE

/datum/unit_test/ai_api_handles_base/Destroy()
	// The brain must not try to detach from a pawn it never attached to.
	cyborg?.ai_api_brain = null
	brain?.pawn = null
	return ..()

/// Checks that the same atom keeps one handle, that different atoms get different ones, and what the tag looks like.
/datum/unit_test/ai_api_handles_base/same_atom_same_handle

/datum/unit_test/ai_api_handles_base/same_atom_same_handle/Run()
	. = ..()
	var/first = table.issue(airlock)
	TEST_ASSERT(ai_api_looks_like_handle(first), "A handle must look like \"#12\", was [first].")
	TEST_ASSERT_EQUAL(table.issue(airlock), first, "The same atom must keep the same handle.")
	TEST_ASSERT(table.issue(pump) != first, "A different atom must get a different handle.")
	TEST_ASSERT_EQUAL(ai_api_handle_tag(table, airlock), "\[[first]]", "The tag shown in results must be the handle in brackets.")
	TEST_ASSERT_EQUAL(ai_api_handle_tag(null, airlock), "", "Without a table there is no tag.")
	TEST_ASSERT(!ai_api_looks_like_handle("\[0x200000f]"), "A game reference must never pass as a handle.")

/// Checks that a handle resolves, and is refused once the thing is deleted, and that unknown handles resolve to nothing.
/datum/unit_test/ai_api_handles_base/resolves_and_expires

/datum/unit_test/ai_api_handles_base/resolves_and_expires/Run()
	. = ..()
	var/obj/machinery/door/airlock/doomed = allocate(/obj/machinery/door/airlock, get_step(run_loc_floor_bottom_left, WEST))
	var/id = table.issue(doomed)
	TEST_ASSERT(table.resolve(id) == doomed, "A handle must resolve to its atom.")
	qdel(doomed)
	TEST_ASSERT(isnull(table.resolve(id)), "A handle of a deleted atom must not resolve.")
	TEST_ASSERT(isnull(table.resolve("#99999")), "A handle that was never issued must not resolve.")
	TEST_ASSERT(isnull(table.resolve(null)), "A missing handle must not resolve.")
	var/datum/ai_api_tool/awareness/sight/examine/cyborg/tool = allocate(/datum/ai_api_tool/awareness/sight/examine/cyborg)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("name" = id))
	TEST_ASSERT(result.is_error && findtext(result.text, "gone"), "A tool must say a deleted thing's handle is gone: [result.text]")

/// Checks that the table drops its oldest handles past the cap, and keeps the newest.
/datum/unit_test/ai_api_handles_base/evicts_oldest

/datum/unit_test/ai_api_handles_base/evicts_oldest/Run()
	. = ..()
	var/oldest = table.issue(airlock)
	for(var/i in 1 to AI_API_HANDLE_MAX_STORED)
		table.issue(allocate(/obj/item/pen))
	TEST_ASSERT(length(table.targets) <= AI_API_HANDLE_MAX_STORED, "The table must stay within its cap, holds [length(table.targets)].")
	TEST_ASSERT(isnull(table.resolve(oldest)), "The oldest handle must have been dropped.")

/// Checks that tools take "#id" as a target: look shows the handle, examine and door_control accept it, and a thing out of sight is refused.
/datum/unit_test/ai_api_handles_base/tools_accept_handles

/datum/unit_test/ai_api_handles_base/tools_accept_handles/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/sight/look/cyborg/look_tool = allocate(/datum/ai_api_tool/awareness/sight/look/cyborg)
	look_tool.execute(brain, list()) // Looking is what issues handles to what the cyborg sees.
	var/datum/ai_api_tool/awareness/sight/search_view/cyborg/search_tool = allocate(/datum/ai_api_tool/awareness/sight/search_view/cyborg)
	var/datum/ai_api_tool_result/search_result = search_tool.execute(brain, list("query" = "pump"))
	var/pump_id = table.issue(pump)
	TEST_ASSERT(findtext(search_result.text, "\[[pump_id]]"), "A search must show the pump's handle: [search_result.text]")
	var/datum/ai_api_tool/awareness/sight/examine/cyborg/examine_tool = allocate(/datum/ai_api_tool/awareness/sight/examine/cyborg)
	var/datum/ai_api_tool_result/result = examine_tool.execute(brain, list("name" = pump_id))
	TEST_ASSERT(!result.is_error, "examine must accept a handle of something in view: [result.text]")
	var/datum/ai_api_tool/awareness/control/door_control/cyborg/door_tool = allocate(/datum/ai_api_tool/awareness/control/door_control/cyborg)
	result = door_tool.execute(brain, list("door" = table.issue(airlock), "action" = AI_API_DOOR_OPEN))
	TEST_ASSERT(!result.is_error, "door_control must open a door given by its handle: [result.text]")
	TEST_ASSERT(!airlock.density, "The airlock must be open.")
	var/obj/machinery/door/airlock/far_door = allocate(/obj/machinery/door/airlock, run_loc_floor_top_right)
	far_door.moveToNullspace() // The test room is all in a cyborg's view, so nullspace is the only place out of sight.
	var/far_id = table.issue(far_door)
	result = door_tool.execute(brain, list("door" = far_id, "action" = AI_API_DOOR_OPEN))
	TEST_ASSERT(result.is_error, "A handle is a name, not permission: a door out of sight must be refused.")
	TEST_ASSERT(far_door.density, "A refused door_control must not open the door.")
	result = door_tool.execute(brain, list("door" = pump_id, "action" = AI_API_DOOR_OPEN))
	TEST_ASSERT(result.is_error, "A handle of something that is not a door must be refused by door_control.")

/// Checks that check_handles reports the pump's state, a door's state, and says so for a gone or out of sight handle.
/datum/unit_test/ai_api_handles_base/check_handles_reports_state

/datum/unit_test/ai_api_handles_base/check_handles_reports_state/Run()
	. = ..()
	var/datum/ai_api_tool/check_handles/tool = allocate(/datum/ai_api_tool/check_handles)
	var/obj/machinery/door/airlock/far_door = allocate(/obj/machinery/door/airlock, run_loc_floor_top_right)
	far_door.moveToNullspace() // The test room is all in a cyborg's view, so nullspace is the only place out of sight.
	var/obj/item/pen/doomed = allocate(/obj/item/pen, get_step(run_loc_floor_bottom_left, WEST))
	var/doomed_id = table.issue(doomed)
	qdel(doomed)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("handles" = list(table.issue(pump), table.issue(second_pump), table.issue(airlock), table.issue(far_door), doomed_id, "junk")))
	TEST_ASSERT(!result.is_error, "check_handles must work for a healthy cyborg: [result.text]")
	var/list/lines = splittext(result.text, "\n")
	TEST_ASSERT_EQUAL(length(lines), 6, "check_handles must give one line per handle: [result.text]")
	TEST_ASSERT(findtext(lines[1], ": on"), "The pump that is on must read on: [lines[1]]")
	TEST_ASSERT(findtext(lines[2], ": off"), "The pump that is off must read off: [lines[2]]")
	TEST_ASSERT(findtext(lines[3], "closed"), "The closed airlock must read closed: [lines[3]]")
	TEST_ASSERT(findtext(lines[4], "out of view"), "A door out of sight must not be read: [lines[4]]")
	TEST_ASSERT(findtext(lines[5], "gone"), "A deleted thing must read gone: [lines[5]]")
	TEST_ASSERT(findtext(lines[6], "not a handle"), "Text that is no handle must be said so: [lines[6]]")
	TEST_ASSERT(check_handles_refuses_bad_input(tool), "check_handles must refuse a missing list.")

/// Returns TRUE if check_handles gives an error for input with no handles list.
/datum/unit_test/ai_api_handles_base/proc/check_handles_refuses_bad_input(datum/ai_api_tool/check_handles/tool)
	return tool.execute(brain, list()).is_error && tool.execute(brain, list("handles" = list())).is_error

/// Checks that the batch form of interface_set_power sets every machine and reports one line each.
/datum/unit_test/ai_api_handles_base/batch_set_power

/datum/unit_test/ai_api_handles_base/batch_set_power/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/interface/interface_set_power/cyborg_test/tool = allocate(/datum/ai_api_tool/awareness/interface/interface_set_power/cyborg_test)
	var/list/ids = list(table.issue(pump), table.issue(second_pump))
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("targets" = ids, "on" = FALSE))
	TEST_ASSERT(!result.is_error, "The batch form must report instead of failing as a whole: [result.text]")
	TEST_ASSERT_EQUAL(length(splittext(result.text, "\n")), 2, "The batch must report one line per target: [result.text]")
	TEST_ASSERT(!pump.on, "The pump that was on must now be off: [result.text]")
	TEST_ASSERT(!second_pump.on, "The pump that was off must stay off: [result.text]")
	result = tool.execute(brain, list("targets" = list(), "on" = TRUE))
	TEST_ASSERT(result.is_error, "An empty targets list must be refused.")

/// Checks handles written as our listings print them ("name [#n]") find the thing, in the shared lookup and the table.
/datum/unit_test/ai_api_handles_base/decorated_handles

/datum/unit_test/ai_api_handles_base/decorated_handles/Run()
	. = ..()
	var/id = table.issue(pump)
	TEST_ASSERT_EQUAL(ai_api_extract_handle("[pump.name] \[[id]]"), id, "A name followed by [id] in brackets must give the handle.")
	TEST_ASSERT_EQUAL(ai_api_extract_handle("\[[id]]"), id, "A bracketed handle must give the handle.")
	TEST_ASSERT_EQUAL(ai_api_extract_handle(id), id, "A bare handle must give the handle.")
	TEST_ASSERT_NULL(ai_api_extract_handle("Door #3"), "A name that merely ends in a number is not a handle.")
	TEST_ASSERT_NULL(ai_api_extract_handle("[pump.name] (12)"), "A number without the hash is not a handle.")
	TEST_ASSERT_NULL(ai_api_extract_handle(null), "No text is no handle.")
	TEST_ASSERT_EQUAL(table.resolve("chem dispenser \[[id]]"), pump, "The table must resolve a decorated handle.")
	var/datum/ai_api_tool/awareness/matcher = allocate(/datum/ai_api_tool/awareness)
	TEST_ASSERT_EQUAL(matcher.lookup_handle(cyborg, "[pump.name] \[[id]]"), pump, "lookup_handle must accept a decorated handle.")
	TEST_ASSERT_NULL(matcher.lookup_handle(cyborg, pump.name), "A plain name must still not be a handle.")
	TEST_ASSERT(ai_api_is_bare_handle(id) && !ai_api_is_bare_handle("x \[[id]]"), "Only a bare handle is bare.")
