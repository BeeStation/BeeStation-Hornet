/// The sleeper tool's targets, and a cyborg shut inside a sleeper: it cannot shut itself in, and it can get out.
/datum/unit_test/ai_api_sleeper_inside
	abstract_type = /datum/unit_test/ai_api_sleeper_inside
	/// The cyborg that plays the brain's body.
	var/mob/living/silicon/robot/cyborg
	/// The sleeper under test, open and powered.
	var/obj/machinery/sleeper/sleeper
	/// The brain the tool runs for.
	var/datum/ai_api_brain/ai/brain
	/// The sleeper tool.
	var/datum/ai_api_tool/awareness/control/sleeper/tool

/datum/unit_test/ai_api_sleeper_inside/Run()
	cyborg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	sleeper = allocate(/obj/machinery/sleeper, run_loc_floor_bottom_left)
	sleeper.machine_stat &= ~(NOPOWER | BROKEN)
	brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = cyborg
	tool = allocate(/datum/ai_api_tool/awareness/control/sleeper)
	check()
	brain.pawn = null

/// Overridden by the cases.
/datum/unit_test/ai_api_sleeper_inside/proc/check()
	return

/// A handle with or without its #, or worded, and coordinates, all name a sleeper.
/datum/unit_test/ai_api_sleeper_inside/targets

/datum/unit_test/ai_api_sleeper_inside/targets/check()
	TEST_ASSERT_EQUAL(tool.normalize_target("#180"), "#180", "A handle must stay as it is.")
	TEST_ASSERT_EQUAL(tool.normalize_target("180"), "#180", "A bare number must become a handle.")
	TEST_ASSERT_EQUAL(tool.normalize_target("sleeper 180"), "#180", "A worded handle must become a handle.")
	TEST_ASSERT_EQUAL(tool.normalize_target("sleeper"), "sleeper", "A name must stay a name.")
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("sleeper" = "[sleeper.x],[sleeper.y]"))
	TEST_ASSERT(!result.is_error, "Coordinates must find the sleeper: [result.text]")
	result = tool.execute(brain, list("sleeper" = "[sleeper.x + 20],[sleeper.y]"))
	TEST_ASSERT(result.is_error, "Coordinates with no sleeper must be an error.")

/// A cyborg standing on an open sleeper's tile cannot close it: that would shut the cyborg in.
/datum/unit_test/ai_api_sleeper_inside/no_self_shut

/datum/unit_test/ai_api_sleeper_inside/no_self_shut/check()
	TEST_ASSERT(sleeper.state_open, "The premise: the sleeper starts open.")
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("sleeper" = sleeper.name, "action" = AI_API_SLEEPER_DOOR))
	TEST_ASSERT(result.is_error, "Closing the door with the cyborg on its tile must be refused.")
	TEST_ASSERT(findtext(result.text, "shut you inside"), "The error must say why: [result.text]")
	TEST_ASSERT(isturf(cyborg.loc), "The cyborg must still be on its tile.")
	TEST_ASSERT_NULL(sleeper.occupant, "Nobody may be inside the sleeper.")

/// A cyborg inside a sleeper reads it, and its door and eject actions get it out.
/datum/unit_test/ai_api_sleeper_inside/climb_out

/datum/unit_test/ai_api_sleeper_inside/climb_out/check()
	sleeper.close_machine(cyborg)
	TEST_ASSERT_EQUAL(cyborg.loc, sleeper, "The premise: the cyborg is shut inside.")
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("sleeper" = "whatever"))
	TEST_ASSERT(!result.is_error, "A cyborg inside can read its sleeper: [result.text]")
	result = tool.execute(brain, list("sleeper" = "whatever", "action" = AI_API_SLEEPER_INJECT, "chem" = "1"))
	TEST_ASSERT(result.is_error, "Injecting from inside must be refused.")
	result = tool.execute(brain, list("sleeper" = "whatever", "action" = AI_API_SLEEPER_DOOR))
	TEST_ASSERT(!result.is_error, "The door action from inside must get the cyborg out: [result.text]")
	TEST_ASSERT(isturf(cyborg.loc), "The cyborg must be on a tile after the door action.")
	sleeper.close_machine(cyborg)
	result = tool.execute(brain, list("sleeper" = "whatever", "action" = AI_API_SLEEPER_EJECT))
	TEST_ASSERT(!result.is_error && isturf(cyborg.loc), "Eject without a chem from inside must get the cyborg out: [result.text]")

/// cyborg_resist gets a cyborg out of a sleeper, and says so when it is inside nothing.
/datum/unit_test/ai_api_sleeper_inside/resist

/datum/unit_test/ai_api_sleeper_inside/resist/check()
	var/datum/ai_api_brain/borg_action_test_brain/borg_brain = allocate(/datum/ai_api_brain/borg_action_test_brain)
	borg_brain.pawn = cyborg
	var/datum/ai_api_tool/borg_action/resist/leave_tool = allocate(/datum/ai_api_tool/borg_action/resist)
	var/datum/ai_api_tool_result/outside = leave_tool.execute(borg_brain, list())
	TEST_ASSERT(!outside.is_error && findtext(outside.text, "not inside anything"), "Resisting while inside nothing must say so: [outside.text]")
	sleeper.close_machine(cyborg)
	TEST_ASSERT_EQUAL(cyborg.loc, sleeper, "The premise: the cyborg is shut inside.")
	var/datum/ai_api_tool_result/result = leave_tool.execute(borg_brain, list())
	TEST_ASSERT(!result.is_error, "Resisting must work: [result.text]")
	TEST_ASSERT(isturf(cyborg.loc), "The cyborg must be out of the sleeper: [result.text]")
	TEST_ASSERT(findtext(result.text, "stepped out"), "The result must say so: [result.text]")
	borg_brain.pawn = null

/// The same tool gets a cyborg out of a locker, and a shut recharging station opens for it.
/datum/unit_test/ai_api_sleeper_inside/resist_closet

/datum/unit_test/ai_api_sleeper_inside/resist_closet/check()
	var/datum/ai_api_brain/borg_action_test_brain/borg_brain = allocate(/datum/ai_api_brain/borg_action_test_brain)
	borg_brain.pawn = cyborg
	var/datum/ai_api_tool/borg_action/resist/resist_tool = allocate(/datum/ai_api_tool/borg_action/resist)
	var/obj/structure/closet/locker = allocate(/obj/structure/closet, get_step(run_loc_floor_bottom_left, EAST))
	locker.close()
	cyborg.forceMove(locker)
	cyborg.next_move = 0
	var/datum/ai_api_tool_result/result = resist_tool.execute(borg_brain, list())
	TEST_ASSERT(!result.is_error, "Resisting in a locker must not be an error: [result.text]")
	TEST_ASSERT(isturf(cyborg.loc), "An unlocked locker must let the cyborg out: [result.text]")
	locker.welded = TRUE
	locker.close()
	cyborg.forceMove(locker)
	result = resist_tool.execute(borg_brain, list())
	TEST_ASSERT(findtext(result.text, "welded"), "A welded locker must say it is welded and how long it takes: [result.text]")
	borg_brain.pawn = null
