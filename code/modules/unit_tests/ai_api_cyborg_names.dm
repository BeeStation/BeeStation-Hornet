/// Checks the game's naming rules as the rename tool applies them: markup, empty, duplicate and valid names.
/datum/unit_test/ai_api_cyborg_name_rules

/datum/unit_test/ai_api_cyborg_name_rules/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/mob/living/silicon/robot/other = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	other.fully_replace_character_name(other.real_name, "Sparky Prime")
	TEST_ASSERT(ai_api_cyborg_get_name_problem(borg, "<b>Bold</b>"), "A name with markup must be refused.")
	TEST_ASSERT(ai_api_cyborg_get_name_problem(borg, ""), "An empty name must be refused.")
	TEST_ASSERT(ai_api_cyborg_get_name_problem(borg, "sparky prime"), "A name another silicon has must be refused, ignoring case.")
	TEST_ASSERT(ai_api_cyborg_get_name_problem(borg, borg.real_name), "Keeping the same name must be refused.")
	TEST_ASSERT(ai_api_cyborg_get_name_problem(borg, "Abcdefghijabcdefghijabcdefghijabcdefghijabcdefghij"), "A name over the length limit must be refused.")
	TEST_ASSERT_NULL(ai_api_cyborg_get_name_problem(borg, "Ferris Wheel"), "A fresh, ordinary name must be accepted.")

/// Checks that renaming uses the game's rename path, names the AI-visible name and starts the cooldown.
/datum/unit_test/ai_api_cyborg_rename_cooldown

/datum/unit_test/ai_api_cyborg_rename_cooldown/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_api_brain/cyborg/brain = allocate(/datum/ai_api_brain/cyborg)
	brain.pawn = borg
	TEST_ASSERT_EQUAL(brain.get_rename_wait(), 0, "The first rename must be free.")
	TEST_ASSERT(brain.apply_rename("Ferris Wheel"), "A valid name must change the cyborg's name.")
	TEST_ASSERT_EQUAL(borg.real_name, "Ferris Wheel", "The cyborg must carry the new name.")
	TEST_ASSERT_EQUAL(borg.custom_name, "Ferris Wheel", "The custom name must be kept, as the game's own rename does.")
	TEST_ASSERT(brain.get_rename_wait() > 0, "A second rename must wait for the cooldown.")
	brain.last_rename_time = world.time - AI_API_CYBORG_RENAME_COOLDOWN
	TEST_ASSERT_EQUAL(brain.get_rename_wait(), 0, "The cooldown must end.")
	brain.pawn = null // The brain never attached, so it must not detach.

/// Checks that the rename tool refuses a call with no name.
/datum/unit_test/ai_api_cyborg_rename_tool

/datum/unit_test/ai_api_cyborg_rename_tool/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_api_brain/cyborg/brain = allocate(/datum/ai_api_brain/cyborg)
	brain.pawn = borg
	var/datum/ai_api_tool/borg_action/rename/tool = allocate(/datum/ai_api_tool/borg_action/rename)
	var/datum/ai_api_tool_result/missing = tool.execute(brain, list())
	TEST_ASSERT(missing.is_error, "A missing name must give an error.")
	brain.pawn = null // The brain never attached, so it must not detach.

/// How long a model change takes to finish, in deciseconds.
#define BORG_NAME_TRANSFORM_WAIT (5 SECONDS)

/// Checks the first-tick name suggestion: not for a Default cyborg, once for a cyborg with a model.
/datum/unit_test/ai_api_cyborg_name_suggestion

/datum/unit_test/ai_api_cyborg_name_suggestion/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_api_brain/cyborg/brain = allocate(/datum/ai_api_brain/cyborg)
	brain.pawn = borg
	brain.suggest_name_once()
	TEST_ASSERT_EQUAL(length(brain.events), 0, "A cyborg with no model yet must not be told to pick a name.")
	borg.model.transform_to(/obj/item/robot_model/engineering)
	sleep(BORG_NAME_TRANSFORM_WAIT)
	brain.suggest_name_once()
	brain.suggest_name_once()
	TEST_ASSERT_EQUAL(length(brain.events), 1, "A cyborg with a model must be told once.")
	brain.pawn = null // The brain never attached, so it must not detach.

#undef BORG_NAME_TRANSFORM_WAIT

/// Checks that losing an AI (dead, carded, unlinked) gives one event and self-directed work, and that a new AI gives one event naming it.
/datum/unit_test/ai_api_cyborg_no_ai

/datum/unit_test/ai_api_cyborg_no_ai/Run()
	var/mob/living/silicon/ai/ai = allocate(/mob/living/silicon/ai, run_loc_floor_bottom_left, null, allocate(/mob/living/carbon/human/consistent))
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_api_brain/cyborg/brain = allocate(/datum/ai_api_brain/cyborg)
	brain.pawn = borg
	borg.set_connected_ai(ai)
	brain.known_ai_ref = WEAKREF(ai)
	TEST_ASSERT(findtext(brain.get_connected_ai_text(), "(human player)"), "An AI no Claude brain plays must be shown as a human player: [brain.get_connected_ai_text()]")
	TEST_ASSERT(brain.is_order_from_linked_ai(ai), "The linked AI's binary line must be an order.")
	TEST_ASSERT(!brain.is_order_from_linked_ai(borg), "Another speaker's line must not be an order.")
	ai.stat = DEAD
	brain.refresh_ai_link()
	brain.refresh_ai_link()
	TEST_ASSERT_EQUAL(length(brain.events), 1, "Losing the AI must give exactly one event.")
	TEST_ASSERT(brain.self_directed, "A cyborg without a working AI must be self-directed.")
	TEST_ASSERT_EQUAL(brain.ai_loss_reason, AI_API_CYBORG_AI_LOSS_DEAD, "The reason must be that the AI died.")
	TEST_ASSERT(findtext(brain.get_connected_ai_text(), "No AI: self-directed"), "The context must say the cyborg is self-directed.")
	TEST_ASSERT(!brain.is_order_from_linked_ai(ai), "A dead AI gives no orders.")
	ai.stat = CONSCIOUS
	brain.refresh_ai_link()
	TEST_ASSERT_EQUAL(length(brain.events), 2, "The AI coming back must give one more event.")
	TEST_ASSERT(!brain.self_directed, "A cyborg with a working AI must not be self-directed.")
	borg.set_connected_ai(null)
	brain.refresh_ai_link()
	TEST_ASSERT_EQUAL(brain.ai_loss_reason, AI_API_CYBORG_AI_LOSS_UNLINKED, "A cut link must be reported as unlinked.")
	TEST_ASSERT_EQUAL(length(brain.events), 3, "Unlinking must give one event.")
	brain.pawn = null // The brain never attached, so it must not detach.

/// Checks that the AI's cyborg state marks Claude and human cyborgs.
/datum/unit_test/ai_api_cyborg_state_labels

/datum/unit_test/ai_api_cyborg_state_labels/Run()
	var/mob/living/silicon/ai/ai = allocate(/mob/living/silicon/ai, run_loc_floor_bottom_left, null, allocate(/mob/living/carbon/human/consistent))
	var/datum/ai_api_brain/ai/ai_brain = allocate(/datum/ai_api_brain/ai)
	ai_brain.pawn = ai
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/datum/ai_api_brain/cyborg/borg_brain = allocate(/datum/ai_api_brain/cyborg)
	TEST_ASSERT_EQUAL(ai_brain.get_cyborg_control_label(borg, borg_brain), AI_API_CYBORG_LABEL_CLAUDE, "A cyborg with a Claude brain must be marked claude.")
	TEST_ASSERT_EQUAL(ai_brain.get_cyborg_control_label(borg, null), AI_API_CYBORG_LABEL_HUMAN, "A cyborg with no Claude brain must be marked human.")
	ai_brain.pawn = null
