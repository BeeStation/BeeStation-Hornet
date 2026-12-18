/// How long a model change takes to finish, in deciseconds.
#define BORG_IDLE_TRANSFORM_WAIT (5 SECONDS)

/// Checks that a Default cyborg picks one of the priority models, and that a cyborg that has one refuses.
/datum/unit_test/ai_api_cyborg_idle_pick_model

/datum/unit_test/ai_api_cyborg_idle_pick_model/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_api_brain/cyborg/brain = allocate(/datum/ai_api_brain/cyborg)
	brain.pawn = borg
	TEST_ASSERT(findtext(brain.get_existing_models_text(), "already") || findtext(brain.get_existing_models_text(), "No other"), "The cyborg must say which models exist.")
	brain.maybe_choose_model()
	TEST_ASSERT(brain.is_default_model(), "A cyborg that has not asked yet must not pick a model.")
	brain.asked_model_time = world.time
	brain.maybe_choose_model()
	TEST_ASSERT(brain.is_default_model(), "A cyborg must wait for the ask window before it picks.")
	brain.pawn = null // The brain never attached, so it must not detach.
	var/chosen_name = ai_api_cyborg_pick_needed_model(borg)
	TEST_ASSERT(chosen_name in AI_API_CYBORG_MODEL_PRIORITY, "A Default cyborg must pick a model from the priority list, got [chosen_name].")
	sleep(BORG_IDLE_TRANSFORM_WAIT)
	TEST_ASSERT(borg.model.type != /obj/item/robot_model, "The cyborg must have changed model.")
	TEST_ASSERT_NULL(ai_api_cyborg_pick_needed_model(borg), "A cyborg that has a model must not pick another.")

#undef BORG_IDLE_TRANSFORM_WAIT

/// Checks that an order from the AI ends self-directed work and is remembered, and that an idle cyborg is described as idle.
/datum/unit_test/ai_api_cyborg_idle_order

/datum/unit_test/ai_api_cyborg_idle_order/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_api_brain/cyborg/brain = allocate(/datum/ai_api_brain/cyborg)
	brain.pawn = borg
	ai_api_attach_cyborg_controller(borg)
	TEST_ASSERT(findtext(brain.get_activity_text(), "idle"), "A cyborg with no task must be described as idle.")
	brain.self_directed = TRUE
	brain.note_order()
	TEST_ASSERT(!brain.self_directed, "An order must end self-directed work.")
	TEST_ASSERT(brain.last_order_time, "An order must be remembered.")
	ai_api_detach_cyborg_controller(borg)
	brain.pawn = null // The brain never attached, so it must not detach.

/// Checks that the AI's state block names each linked cyborg with its model, and nudges when none has had an order.
/datum/unit_test/ai_api_cyborg_idle_ai_state

/datum/unit_test/ai_api_cyborg_idle_ai_state/Run()
	var/mob/living/silicon/ai/ai = allocate(/mob/living/silicon/ai, run_loc_floor_bottom_left, null, allocate(/mob/living/carbon/human/consistent))
	var/datum/ai_api_brain/ai/ai_brain = allocate(/datum/ai_api_brain/ai)
	ai_brain.pawn = ai
	TEST_ASSERT_EQUAL(ai_brain.get_cyborg_state_section(), "", "An AI with no cyborgs must have an empty section.")
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	ai.connected_robots += borg
	var/datum/ai_api_brain/cyborg/borg_brain = allocate(/datum/ai_api_brain/cyborg)
	borg_brain.pawn = borg
	borg.ai_api_brain = borg_brain
	borg_brain.idle_since = world.time
	var/section = ai_brain.get_cyborg_state_section()
	TEST_ASSERT(findtext(section, "Default"), "The section must show the Default model: [section]")
	TEST_ASSERT(findtext(section, "idle"), "The section must show the idle cyborg: [section]")
	TEST_ASSERT(findtext(section, AI_API_CYBORG_NUDGE_TEXT), "With no order ever given, the section must nudge: [section]")
	borg_brain.last_order_time = world.time
	TEST_ASSERT(!findtext(ai_brain.get_cyborg_state_section(), AI_API_CYBORG_NUDGE_TEXT), "Once an order was given, the nudge must go.")
	borg.ai_api_brain = null
	borg_brain.pawn = null
	ai_brain.pawn = null

/// Checks that an item on the cyborg's own tile is seen, though its distance is -1.
/datum/unit_test/ai_api_cyborg_visible_own_tile

/datum/unit_test/ai_api_cyborg_visible_own_tile/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/obj/item/pen/pen = allocate(/obj/item/pen, run_loc_floor_bottom_left)
	var/datum/ai_api_tool/borg_action/status/tool = allocate(/datum/ai_api_tool/borg_action/status)
	var/list/seen = tool.get_visible(borg)
	TEST_ASSERT(pen in assoc_to_values(seen), "An item on the cyborg's own tile must be listed.")
