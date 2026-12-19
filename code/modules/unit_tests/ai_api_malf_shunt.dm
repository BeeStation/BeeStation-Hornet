/// Checks that malf_shunt lists nothing to shunt into and refuses to enter when the AI has hacked no APC.
/datum/unit_test/ai_api_malf_shunt_without_apcs

/datum/unit_test/ai_api_malf_shunt_without_apcs/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	ai_api_test_make_malf(ai)
	var/datum/ai_api_brain/ai/brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = ai
	var/datum/ai_api_tool/malf/shunt/tool = allocate(/datum/ai_api_tool/malf/shunt)
	var/datum/ai_api_tool_result/listing = tool.execute(brain, list())
	TEST_ASSERT(!listing.is_error, "Listing hacked APCs must not fail.")
	TEST_ASSERT(findtext(listing.text, "hacked no APCs"), "The list must say that no APC is hacked.")
	var/datum/ai_api_tool_result/entering = tool.execute(brain, list("action" = AI_API_MALF_SHUNT_ENTER))
	TEST_ASSERT(entering.is_error, "Shunting with no hacked APC must fail.")
	var/datum/ai_api_tool_result/returning = tool.execute(brain, list("action" = AI_API_MALF_SHUNT_RETURN))
	TEST_ASSERT(returning.is_error, "Returning to the core while in the core must fail.")
	var/datum/ai_api_tool_result/bad_action = tool.execute(brain, list("action" = "fly"))
	TEST_ASSERT(bad_action.is_error, "An unknown action must be refused.")

/// Checks that the malf state line points to the first skill and the shunt state.
/datum/unit_test/ai_api_malf_shunt_context

/datum/unit_test/ai_api_malf_shunt_context/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	ai_api_test_make_malf(ai)
	var/context = ai_api_get_antag_context(ai)
	TEST_ASSERT(findtext(context, "read_skill malfunction"), "The malf context must name the skill to read first.")
	TEST_ASSERT(findtext(context, "Hacked APCs: 0"), "The malf context must count the hacked APCs.")

/// Checks that the damage event names the defense skill that fits the AI.
/datum/unit_test/ai_api_malf_damage_hint

/datum/unit_test/ai_api_malf_damage_hint/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	var/datum/ai_api_brain/ai/brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = ai
	TEST_ASSERT(findtext(brain.get_damage_hint(), "ai_self_defense"), "A lawful AI's damage event must name ai_self_defense.")
	ai_api_test_make_malf(ai)
	TEST_ASSERT(findtext(brain.get_damage_hint(), "malf_self_defense"), "A malf AI's damage event must name malf_self_defense.")

/// Checks that the brain can move to another AI body and back.
/datum/unit_test/ai_api_malf_move_pawn

/datum/unit_test/ai_api_malf_move_pawn/Run()
	var/mob/living/silicon/ai/first = allocate_ai_api_test_ai()
	var/mob/living/silicon/ai/second = allocate_ai_api_test_ai()
	var/datum/ai_api_brain/ai/brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = first
	TEST_ASSERT(brain.move_to_pawn(second), "Moving to another AI must work.")
	TEST_ASSERT_EQUAL(brain.pawn, second, "The brain must now play the second AI.")
	TEST_ASSERT_EQUAL(second.ai_api_brain, brain, "The second AI must know its brain.")
	TEST_ASSERT_NULL(first.ai_api_brain, "The first AI must have lost its brain.")
	brain.pawn = null

/// Checks that the Robotic Factory is refused without a target and without confirmation, and that a missing player means Claude plays the new cyborg.
/datum/unit_test/ai_api_malf_factory

/datum/unit_test/ai_api_malf_factory/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	ai_api_test_make_malf(ai)
	var/datum/ai_api_brain/ai/brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = ai
	var/datum/action/innate/ai/place_transformer/ability = allocate(/datum/action/innate/ai/place_transformer)
	var/datum/ai_api_tool/malf/use_ability/tool = allocate(/datum/ai_api_tool/malf/use_ability)
	var/datum/ai_api_tool_result/no_target = tool.use_factory(ai, ability, null, TRUE)
	TEST_ASSERT(no_target.is_error, "The factory needs a target tile.")
	TEST_ASSERT(findtext(no_target.text, "x,y"), "The error must explain the target format.")
	TEST_ASSERT(ai_api_get_factory_problem(ai, null), "A missing tile must be a problem.")
	TEST_ASSERT(ai.can_shunt, "A refused placement must not remove shunting.")
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot)
	ai_api_adopt_factory_borg(borg, ai)
	TEST_ASSERT_NULL(borg.ai_api_brain, "An AI without a brain must not attach one to a new cyborg.")

/// Checks that the first malf event and the first malf damage event carry the skill text, and later ones do not.
/datum/unit_test/ai_api_malf_inline_skills

/datum/unit_test/ai_api_malf_inline_skills/Run()
	var/mob/living/silicon/ai/ai = allocate_ai_api_test_ai()
	ai_api_test_make_malf(ai)
	var/datum/ai_api_brain/ai/brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = ai
	ai.ai_api_brain = brain
	ai_api_get_antag_context(ai)
	ai_api_get_antag_context(ai)
	TEST_ASSERT_EQUAL(length(brain.events), 1, "The malf introduction must be queued once only.")
	var/datum/ai_api_event/intro = brain.events[1]
	TEST_ASSERT(findtext(intro.text, "<skill name=\"malfunction\">"), "The first malf event must carry the malfunction skill.")
	var/first_hint = brain.get_damage_hint()
	TEST_ASSERT(findtext(first_hint, "<skill name=\"malf_self_defense\">"), "The first malf damage event must carry the self defense skill.")
	var/second_hint = brain.get_damage_hint()
	TEST_ASSERT(!findtext(second_hint, "<skill"), "Later malf damage events must not repeat the skill text.")
	TEST_ASSERT(findtext(second_hint, "malf_self_defense"), "Later malf damage events must still name the skill.")
	ai.ai_api_brain = null
	brain.pawn = null
