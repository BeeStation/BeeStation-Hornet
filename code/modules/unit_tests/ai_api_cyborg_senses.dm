/// Name that nothing in the test room has.
#define AI_API_CYBORG_TEST_UNKNOWN "zzz no such thing"

/// Spawns a cyborg with a brain pointed at it and an airlock beside it for the cyborg sense tool tests.
/datum/unit_test/ai_api_cyborg_senses_base
	abstract_type = /datum/unit_test/ai_api_cyborg_senses_base
	/// The cyborg the tools act as.
	var/mob/living/silicon/robot/cyborg
	/// The brain that plays it. The tools only read its pawn, so the AI brain type serves.
	var/datum/ai_api_brain/ai/brain
	/// An airlock next to the cyborg.
	var/obj/machinery/door/airlock/airlock
	/// A machine next to the cyborg. Closed doors are left out of look, so the look test needs another machine.
	var/obj/machinery/recharger/recharger

/datum/unit_test/ai_api_cyborg_senses_base/Run()
	cyborg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	TEST_ASSERT(!QDELETED(cyborg), "A cyborg made for the tests must not delete itself on Initialize.")
	brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = cyborg
	airlock = allocate(/obj/machinery/door/airlock, get_step(run_loc_floor_bottom_left, EAST))
	recharger = allocate(/obj/machinery/recharger, get_step(run_loc_floor_bottom_left, NORTH))

/datum/unit_test/ai_api_cyborg_senses_base/Destroy()
	// The brain must not try to detach from a pawn it never attached to.
	brain?.pawn = null
	return ..()

/// Checks that cyborg_look reports a machine next to the cyborg, with no camera involved.
/datum/unit_test/ai_api_cyborg_senses_base/look_sees_neighbour

/datum/unit_test/ai_api_cyborg_senses_base/look_sees_neighbour/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/sight/look/cyborg/tool = allocate(/datum/ai_api_tool/awareness/sight/look/cyborg)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list())
	TEST_ASSERT(!result.is_error, "cyborg_look must work for a healthy cyborg: [result.text]")
	TEST_ASSERT(findtext(result.text, recharger.name), "cyborg_look must list the machine next to the cyborg: [result.text]")

/// Checks that a dead cyborg cannot look, and that the AI's look refuses a cyborg's brain.
/datum/unit_test/ai_api_cyborg_senses_base/look_refuses_dead_and_wrong_body

/datum/unit_test/ai_api_cyborg_senses_base/look_refuses_dead_and_wrong_body/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/sight/look/ai_tool = allocate(/datum/ai_api_tool/awareness/sight/look)
	TEST_ASSERT(ai_tool.execute(brain, list()).is_error, "The AI's look must refuse a brain that plays a cyborg.")
	var/datum/ai_api_tool/awareness/sight/look/cyborg/tool = allocate(/datum/ai_api_tool/awareness/sight/look/cyborg)
	cyborg.stat = DEAD
	TEST_ASSERT(tool.execute(brain, list()).is_error, "cyborg_look must refuse a dead cyborg.")

/// Checks that cyborg_examine fails on a name nothing has.
/datum/unit_test/ai_api_cyborg_senses_base/examine_unknown

/datum/unit_test/ai_api_cyborg_senses_base/examine_unknown/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/sight/examine/cyborg/tool = allocate(/datum/ai_api_tool/awareness/sight/examine/cyborg)
	TEST_ASSERT(tool.execute(brain, list("name" = AI_API_CYBORG_TEST_UNKNOWN)).is_error, "cyborg_examine must fail on an unknown name.")
	TEST_ASSERT(tool.execute(brain, list()).is_error, "cyborg_examine must fail without a name.")

/// Checks that cyborg_door_control rejects an unknown door, an unknown action and a door out of sight.
/datum/unit_test/ai_api_cyborg_senses_base/door_rejects

/datum/unit_test/ai_api_cyborg_senses_base/door_rejects/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/control/door_control/cyborg/tool = allocate(/datum/ai_api_tool/awareness/control/door_control/cyborg)
	var/obj/machinery/door/airlock/far_door = allocate(/obj/machinery/door/airlock, locate(1, 1, run_loc_floor_bottom_left.z)) // The test room is open, so its far corner is in the cyborg's sight: use the map's corner.
	far_door.name = "unseen test airlock" // The name must differ from the visible airlock's, or the lookup finds that one.
	TEST_ASSERT(tool.execute(brain, list("door" = AI_API_CYBORG_TEST_UNKNOWN, "action" = AI_API_DOOR_OPEN)).is_error, "cyborg_door_control must reject a door that does not exist.")
	TEST_ASSERT(tool.execute(brain, list("door" = far_door.name, "action" = AI_API_DOOR_OPEN)).is_error, "cyborg_door_control must reject a door the cyborg cannot see.")
	TEST_ASSERT(far_door.density, "A rejected cyborg_door_control must not open the door.")
	TEST_ASSERT(tool.execute(brain, list("door" = airlock.name, "action" = AI_API_CYBORG_TEST_UNKNOWN)).is_error, "cyborg_door_control must reject an unknown action.")

/// Checks that cyborg_interface_action refuses an action that is not in the registry.
/datum/unit_test/ai_api_cyborg_senses_base/interface_action_not_in_registry

/datum/unit_test/ai_api_cyborg_senses_base/interface_action_not_in_registry/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/interface/interface_action/cyborg/tool = allocate(/datum/ai_api_tool/awareness/interface/interface_action/cyborg)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("target" = airlock.name, "action" = AI_API_CYBORG_TEST_UNKNOWN))
	TEST_ASSERT(result.is_error, "cyborg_interface_action must refuse an action the registry does not list.")
	result = tool.execute(brain, list("target" = AI_API_CYBORG_TEST_UNKNOWN, "action" = "bolt-toggle"))
	TEST_ASSERT(result.is_error, "cyborg_interface_action must refuse an unknown target.")

/// Checks that cyborg_list_interfaces lists the cyborg's tablet and the airlock beside it.
/datum/unit_test/ai_api_cyborg_senses_base/list_interfaces

/datum/unit_test/ai_api_cyborg_senses_base/list_interfaces/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/interface/list_interfaces/cyborg/tool = allocate(/datum/ai_api_tool/awareness/interface/list_interfaces/cyborg)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list())
	TEST_ASSERT(!result.is_error, "cyborg_list_interfaces must work for a healthy cyborg: [result.text]")
	TEST_ASSERT(findtext(result.text, AI_API_UI_OWN_TABLET), "cyborg_list_interfaces must list the cyborg's tablet: [result.text]")
	TEST_ASSERT(findtext(result.text, airlock.name), "cyborg_list_interfaces must list the airlock next to the cyborg: [result.text]")

/// Checks that the bridge's interface trait can be taken off the cyborg again.
/datum/unit_test/ai_api_cyborg_senses_base/trait_release

/datum/unit_test/ai_api_cyborg_senses_base/trait_release/Run()
	. = ..()
	GLOB.ai_api_ui_bridge.prepare_user(cyborg)
	TEST_ASSERT(HAS_TRAIT_FROM(cyborg, TRAIT_PRESERVE_UI_WITHOUT_CLIENT, AI_API_UI_TRAIT_SOURCE), "prepare_user must give the cyborg the trait.")
	cyborg.ai_api_release_interface()
	TEST_ASSERT(!HAS_TRAIT_FROM(cyborg, TRAIT_PRESERVE_UI_WITHOUT_CLIENT, AI_API_UI_TRAIT_SOURCE), "ai_api_release_interface must remove the trait.")

#undef AI_API_CYBORG_TEST_UNKNOWN
