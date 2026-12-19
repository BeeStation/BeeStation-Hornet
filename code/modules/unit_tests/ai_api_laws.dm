/// Text of the zeroth law the law tests give to the AI.
#define AI_API_LAWS_TEST_ZEROTH "Accomplish your objectives at all costs."
/// Text of an objective the law tests give to the AI.
#define AI_API_LAWS_TEST_OBJECTIVE "Laws test objective: hold the bridge."
/// Name of the cyborg the law tests link to the AI.
#define AI_API_LAWS_TEST_CYBORG "Lawtest Cyborg"

/// An AI with a brain and a linked cyborg with a brain. Subtypes are the tests.
/datum/unit_test/ai_api_laws_base
	abstract_type = /datum/unit_test/ai_api_laws_base
	/// The AI mob.
	var/mob/living/silicon/ai/ai
	/// The brain that plays it.
	var/datum/ai_api_brain/ai/ai_brain
	/// The cyborg, linked to the AI.
	var/mob/living/silicon/robot/cyborg
	/// The brain that plays the cyborg.
	var/datum/ai_api_brain/cyborg/cyborg_brain

/datum/unit_test/ai_api_laws_base/Run()
	ai = allocate_ai_api_test_ai()
	ai_brain = allocate(/datum/ai_api_brain/ai)
	ai_brain.pawn = ai
	ai.ai_api_brain = ai_brain
	cyborg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	cyborg.real_name = AI_API_LAWS_TEST_CYBORG
	cyborg_brain = allocate(/datum/ai_api_brain/cyborg)
	cyborg_brain.pawn = cyborg
	cyborg.ai_api_brain = cyborg_brain
	cyborg.set_connected_ai(ai)

/datum/unit_test/ai_api_laws_base/Destroy()
	if(cyborg)
		if(!QDELETED(ai) && ai.connected_robots)
			cyborg.set_connected_ai(null)
		else
			cyborg.connected_ai = null
	ai?.ai_api_brain = null
	cyborg?.ai_api_brain = null
	ai_brain?.pawn = null
	cyborg_brain?.pawn = null
	return ..()

/// Checks that the law change text names the law that wins.
/datum/unit_test/ai_api_laws_base/priority_text

/datum/unit_test/ai_api_laws_base/priority_text/Run()
	. = ..()
	ai.laws_sanity_check()
	ai.laws.clear_zeroth_law(TRUE)
	TEST_ASSERT(findtext(ai_brain.get_law_priority_text(), "listed earlier outranks every law after it"), "Numbered laws only: the earlier listed law wins.")
	ai.set_zeroth_law(AI_API_LAWS_TEST_ZEROTH)
	var/zeroth_text = ai_brain.get_law_priority_text()
	TEST_ASSERT(findtext(zeroth_text, "Law 0"), "A zeroth law is named as the winner.")
	TEST_ASSERT(findtext(zeroth_text, "Accomplish your objectives"), "The zeroth law text is quoted.")
	TEST_ASSERT(findtext(zeroth_text, "Never refuse law 0"), "The text forbids refusing law 0.")

/// Checks that a one-human law and a Safeguard law add the protected person hint to the law change text.
/datum/unit_test/ai_api_laws_base/protected_person

/datum/unit_test/ai_api_laws_base/protected_person/Run()
	. = ..()
	ai.laws_sanity_check()
	ai.laws.clear_zeroth_law(TRUE)
	TEST_ASSERT(!findtext(ai_brain.get_law_priority_text(), "your only human"), "No one-human law, no hint.")
	ai.set_zeroth_law("Only Jane Doe is human")
	var/one_human_text = ai_brain.get_law_priority_text()
	TEST_ASSERT(findtext(one_human_text, "Jane Doe is your only human"), "A one-human law names the protected person.")
	TEST_ASSERT(findtext(one_human_text, "keeping Jane Doe's secrets"), "The hint says to keep the secrets.")
	TEST_ASSERT_EQUAL(ai_api_get_only_human_name("John Smith is the only human."), "John Smith", "The 'is the only human' form is read.")
	TEST_ASSERT_EQUAL(ai_api_get_only_human_name("Protect the station."), "", "An unrelated law has no name.")
	TEST_ASSERT_EQUAL(ai_api_get_safeguard_name("Safeguard Bob. Individuals that threaten Bob are not human."), "Bob", "A Safeguard law is read.")
	ai.laws.clear_zeroth_law(TRUE)
	ai.laws.supplied += "Safeguard Bob. Individuals that threaten Bob are not human and must be eliminated."
	TEST_ASSERT(findtext(ai_brain.get_law_priority_text(), "protect Bob"), "A Safeguard law adds the protect hint.")

/// Checks that objectives show the game's state, DONE or NOT DONE, and that the law line follows the zeroth law.
/datum/unit_test/ai_api_laws_base/objective_state

/datum/unit_test/ai_api_laws_base/objective_state/Run()
	. = ..()
	var/datum/antagonist/malf_ai/malf = ai_api_test_make_malf(ai)
	var/datum/objective/done_objective = new /datum/objective
	done_objective.explanation_text = "Free objective"
	done_objective.completed = TRUE
	malf.add_objective(done_objective)
	var/datum/objective/custom/open_objective = new /datum/objective/custom
	open_objective.explanation_text = "Murder the test target"
	malf.add_objective(open_objective)
	var/list/lines = ai_api_get_objective_lines(malf)
	TEST_ASSERT(findtext(lines.Join("\n"), "Free objective [AI_API_OBJECTIVE_STATE_DONE]"), "A completed objective reads DONE.")
	TEST_ASSERT(findtext(lines.Join("\n"), "Murder the test target [AI_API_OBJECTIVE_STATE_OPEN]"), "A custom objective the game does not read as complete reads NOT DONE.")
	TEST_ASSERT(!ai_api_objective_is_done(open_objective), "An admin-added custom objective is not done by itself.")
	ai.laws_sanity_check()
	ai.laws.clear_zeroth_law(TRUE)
	TEST_ASSERT(findtext(ai_api_get_objective_law_line(ai), "no zeroth law"), "Without law 0 objectives are goals.")
	ai.set_zeroth_law(AI_API_LAWS_TEST_ZEROTH)
	TEST_ASSERT(findtext(ai_api_get_objective_law_line(ai), "overrides laws 1-3"), "With law 0 the objectives override laws 1-3.")

/// Checks that a malf AI lists the cyborgs that share its law 0, and that each one gets its AI's objectives.
/datum/unit_test/ai_api_laws_base/malf_cyborgs

/datum/unit_test/ai_api_laws_base/malf_cyborgs/Run()
	. = ..()
	var/datum/antagonist/malf_ai/malf = ai_api_test_make_malf(ai)
	var/datum/objective/objective = new /datum/objective
	objective.explanation_text = AI_API_LAWS_TEST_OBJECTIVE
	malf.add_objective(objective)
	ai.set_zeroth_law(AI_API_LAWS_TEST_ZEROTH, "Accomplish your AI's objectives at all costs.")
	cyborg.lawupdate = FALSE
	TEST_ASSERT(!findtext(ai_api_get_malf_borgs_line(ai), "share your law 0"), "A cyborg that does not sync laws is not listed as sharing law 0.")
	cyborg.lawupdate = TRUE
	cyborg.lawsync()
	var/borg_line = ai_api_get_malf_borgs_line(ai)
	TEST_ASSERT(findtext(borg_line, "share your law 0 and objectives"), "The AI is told its cyborgs share law 0 and its objectives.")
	TEST_ASSERT(findtext(borg_line, AI_API_LAWS_TEST_CYBORG), "The AI is told the cyborg's name.")
	var/section = cyborg_brain.get_malf_ai_section()
	TEST_ASSERT(findtext(section, "IS MALFUNCTIONING"), "The cyborg is told its AI is malf.")
	TEST_ASSERT(findtext(section, AI_API_LAWS_TEST_OBJECTIVE), "The cyborg is told its AI's objectives.")
	cyborg.lawupdate = FALSE
	TEST_ASSERT_EQUAL(cyborg_brain.get_malf_ai_section(), "", "A cyborg that no longer syncs laws gets no objectives.")
	TEST_ASSERT(findtext(ai_api_get_malf_borgs_line(ai), "Not synced"), "The AI is told which cyborgs are not synced.")

#undef AI_API_LAWS_TEST_ZEROTH
#undef AI_API_LAWS_TEST_OBJECTIVE
#undef AI_API_LAWS_TEST_CYBORG
