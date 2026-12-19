/// Real file the opinion tests save to instead of the real opinions.
#define AI_API_OPINIONS_TEST_FILE "data/ai_api/unit_test_opinions.json"

/// Checks that scores stay in range, reasons are capped, people are ranked and names are cleaned.
/datum/unit_test/ai_api_opinions_scores

/datum/unit_test/ai_api_opinions_scores/Run()
	var/datum/ai_api_opinions/opinions = allocate(/datum/ai_api_opinions)
	TEST_ASSERT_EQUAL(opinions.adjust("Jane Doe", 50, "kind"), AI_API_OPINION_MAX, "A big change must clamp to the maximum.")
	TEST_ASSERT_EQUAL(opinions.adjust("jane doe", -50, "rude"), AI_API_OPINION_MIN, "Names must match ignoring case, and clamp to the minimum.")
	TEST_ASSERT_EQUAL(length(opinions.scores), 1, "One person with different capitals is one entry.")
	for(var/i in 1 to AI_API_OPINION_MAX_REASONS + 2)
		opinions.adjust("Jane Doe", 0, "reason [i]")
	TEST_ASSERT_EQUAL(length(opinions.get_reasons("Jane Doe")), AI_API_OPINION_MAX_REASONS, "Reasons must be capped.")
	var/list/last_reason = opinions.get_reasons("Jane Doe")[AI_API_OPINION_MAX_REASONS]
	TEST_ASSERT_EQUAL(last_reason[2], "reason [AI_API_OPINION_MAX_REASONS + 2]", "The newest reasons must be kept.")
	opinions.set_score("Bob", 4, "fixed a borg")
	opinions.set_score("Cy", -6, "<b>shot</b> you")
	TEST_ASSERT_EQUAL(opinions.get_ranked_names().Join(","), "Bob,Cy,Jane Doe","People must be ranked from most liked to most disliked.")
	TEST_ASSERT_EQUAL(opinions.get_reasons("Cy")[1][2], "bshot/b you", "Angle brackets must be removed from reasons.")
	TEST_ASSERT_NULL(opinions.set_score("   ", 3, "x"), "An empty name must be refused.")
	TEST_ASSERT_NULL(opinions.set_score("Bob", "lots", "x"), "A score that is not a number must be refused.")

/// Checks that the store forgets the weakest feeling when it is full.
/datum/unit_test/ai_api_opinions_capacity

/datum/unit_test/ai_api_opinions_capacity/Run()
	var/datum/ai_api_opinions/opinions = allocate(/datum/ai_api_opinions)
	opinions.set_score("Weak Person", 1, "meh")
	for(var/i in 1 to AI_API_OPINION_MAX_PEOPLE)
		opinions.set_score("Person [i]", 5, "ok")
	TEST_ASSERT_EQUAL(length(opinions.scores), AI_API_OPINION_MAX_PEOPLE, "The store must not grow past its limit.")
	TEST_ASSERT_NULL(opinions.find_name("Weak Person"), "The weakest feeling must be the one forgotten.")

/// Checks that the context block lists only strong feelings about people who are present.
/datum/unit_test/ai_api_opinions_context

/datum/unit_test/ai_api_opinions_context/Run()
	var/datum/ai_api_opinions/opinions = allocate(/datum/ai_api_opinions)
	opinions.set_score("Jane Doe", 6, "fixed your borg")
	opinions.set_score("Bob", -7, "attacked your core")
	opinions.set_score("Far Away", 9, "great")
	opinions.set_score("Lukewarm", 1, "fine")
	var/list/present = list("jane doe" = TRUE, "bob" = TRUE, "lukewarm" = TRUE)
	TEST_ASSERT_EQUAL(opinions.get_context_text(present), "[AI_API_OPINION_LINE_AI] liked Jane Doe +6; disliked Bob -7.", "Only strong feelings about present people must be listed, liked then disliked.")
	TEST_ASSERT_EQUAL(opinions.get_context_text(list()), "", "Nobody present must give no line.")
	TEST_ASSERT_EQUAL(opinions.get_context_text(present, AI_API_OPINION_LINE_CYBORG), "[AI_API_OPINION_LINE_CYBORG] liked Jane Doe +6; disliked Bob -7.", "A cyborg must get the same line with its own start.")
	var/list_text = opinions.get_list_text()
	TEST_ASSERT(findtext(list_text, "Far Away") && findtext(list_text, "Bob"), "The list action must show people who are not present too.")

/// Checks that the context line keeps only the two most liked and two most disliked people, and nothing on one side when that side is empty.
/datum/unit_test/ai_api_opinions_context_top_two

/datum/unit_test/ai_api_opinions_context_top_two/Run()
	var/datum/ai_api_opinions/opinions = allocate(/datum/ai_api_opinions)
	var/list/present = list()
	var/list/feelings = list("A" = 4, "B" = 9, "C" = 6, "D" = -4, "E" = -9, "F" = -6)
	for(var/entry in feelings)
		opinions.set_score(entry, feelings[entry], "test")
		present[LOWER_TEXT(entry)] = TRUE
	TEST_ASSERT_EQUAL(opinions.get_context_text(present), "[AI_API_OPINION_LINE_AI] liked B +9 and C +6; disliked E -9 and F -6.", "Only the top two of each side must be shown, strongest first.")
	var/datum/ai_api_opinions/only_kind = allocate(/datum/ai_api_opinions)
	only_kind.set_score("Kind", 5, "thanked you")
	TEST_ASSERT_EQUAL(only_kind.get_context_text(list("kind" = TRUE)), "[AI_API_OPINION_LINE_AI] liked Kind +5.", "An empty side must not appear.")

/// Checks that repairing a damaged silicon earns favour, only with a repair tool, out of combat mode and when there is damage.
/datum/unit_test/ai_api_opinions_repair

/datum/unit_test/ai_api_opinions_repair/Run()
	var/datum/ai_api_opinions/opinions = allocate(/datum/ai_api_opinions)
	var/mob/living/carbon/human/helper = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/silicon/ai/victim = allocate(/mob/living/silicon/ai)
	helper.fully_replace_character_name(helper.real_name, "Test Helper")
	helper.ckey = "unit_test_helper"
	helper.combat_mode = FALSE
	var/obj/item/weldingtool/welder = allocate(/obj/item/weldingtool)
	opinions.on_attackby(victim, welder, helper, list())
	TEST_ASSERT_EQUAL(opinions.get_score("Test Helper"), 0, "Welding an undamaged silicon must earn nothing.")
	victim.adjustBruteLoss(10)
	opinions.on_attackby(victim, welder, helper, list())
	TEST_ASSERT_EQUAL(opinions.get_score("Test Helper"), AI_API_OPINION_REPAIR_DELTA, "Welding a damaged silicon must earn favour.")
	TEST_ASSERT_EQUAL(opinions.get_reasons("Test Helper")[1][2], AI_API_OPINION_REPAIR_CORE, "The reason must say the AI was repaired.")
	opinions.last_automatic.Cut()
	opinions.on_attackby(victim, allocate(/obj/item), helper, list())
	TEST_ASSERT_EQUAL(opinions.get_score("Test Helper"), AI_API_OPINION_REPAIR_DELTA, "A tool that does not repair must earn nothing.")
	helper.ckey = null

/// Checks that carding the AI and changing its laws are held against the person who did it, but only for players.
/datum/unit_test/ai_api_opinions_forced_changes

/datum/unit_test/ai_api_opinions_forced_changes/Run()
	var/datum/ai_api_opinions/opinions = allocate(/datum/ai_api_opinions)
	var/mob/living/carbon/human/culprit = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/silicon/ai/victim = allocate(/mob/living/silicon/ai)
	culprit.fully_replace_character_name(culprit.real_name, "Test Culprit")
	culprit.ckey = "unit_test_culprit"
	opinions.record_forced_change(culprit, AI_API_OPINION_CARD_DELTA, AI_API_OPINION_CARD)
	TEST_ASSERT_EQUAL(opinions.get_score("Test Culprit"), AI_API_OPINION_CARD_DELTA, "Carding must be held against the person.")
	opinions.record_law_change(victim, culprit)
	TEST_ASSERT_EQUAL(opinions.get_score("Test Culprit"), AI_API_OPINION_CARD_DELTA, "A law change on an AI no Claude brain plays must not be scored.")
	culprit.ckey = null
	opinions.last_automatic.Cut()
	opinions.record_forced_change(culprit, AI_API_OPINION_CARD_DELTA, AI_API_OPINION_CARD)
	TEST_ASSERT_EQUAL(opinions.get_score("Test Culprit"), AI_API_OPINION_CARD_DELTA, "A mob without a player must not be scored.")
	opinions.record_forced_change(null, AI_API_OPINION_CARD_DELTA, AI_API_OPINION_CARD)
	TEST_ASSERT_EQUAL(length(opinions.scores), 1, "Something that is not a person must not be scored.")

/// Checks that an attack on a silicon adds a negative entry once per cooldown.
/datum/unit_test/ai_api_opinions_attack

/datum/unit_test/ai_api_opinions_attack/Run()
	var/datum/ai_api_opinions/opinions = allocate(/datum/ai_api_opinions)
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/silicon/ai/victim = allocate(/mob/living/silicon/ai)
	attacker.fully_replace_character_name(attacker.real_name, "Test Attacker")
	attacker.ckey = "unit_test_attacker"
	attacker.combat_mode = TRUE
	var/obj/item/weapon = allocate(/obj/item)
	weapon.force = 10
	opinions.on_attackby(victim, weapon, attacker, list())
	TEST_ASSERT_EQUAL(opinions.get_score("Test Attacker"), AI_API_OPINION_ATTACK_DELTA, "An attack must add a negative entry.")
	TEST_ASSERT_EQUAL(opinions.get_reasons("Test Attacker")[1][2], AI_API_OPINION_ATTACK_CORE, "The reason must say the core was attacked.")
	opinions.on_attackby(victim, weapon, attacker, list())
	TEST_ASSERT_EQUAL(opinions.get_score("Test Attacker"), AI_API_OPINION_ATTACK_DELTA, "A second hit inside the cooldown must not count again.")
	attacker.combat_mode = FALSE
	opinions.last_automatic.Cut()
	opinions.on_attackby(victim, weapon, attacker, list())
	TEST_ASSERT_EQUAL(opinions.get_score("Test Attacker"), AI_API_OPINION_ATTACK_DELTA, "A hit without combat mode must not count.")
	attacker.ckey = null

/// Checks that opinions survive saving and loading, and that a damaged file is ignored.
/datum/unit_test/ai_api_opinions_persistence

/datum/unit_test/ai_api_opinions_persistence/Run()
	fdel(AI_API_OPINIONS_TEST_FILE)
	var/datum/ai_api_opinions/saved = allocate(/datum/ai_api_opinions, AI_API_OPINIONS_TEST_FILE)
	saved.set_score("Jane Doe", 6, "fixed your borg")
	saved.adjust("Bob", -3, "rude")
	var/datum/ai_api_opinions/loaded = allocate(/datum/ai_api_opinions, AI_API_OPINIONS_TEST_FILE)
	loaded.load()
	TEST_ASSERT_EQUAL(loaded.get_score("Jane Doe"), 6, "A saved score must load.")
	TEST_ASSERT_EQUAL(loaded.get_score("Bob"), -3, "Every saved person must load.")
	TEST_ASSERT_EQUAL(loaded.get_reasons("Jane Doe")[1][2], "fixed your borg", "Reasons must load.")
	rustg_file_write("{not json", AI_API_OPINIONS_TEST_FILE)
	var/datum/ai_api_opinions/damaged = allocate(/datum/ai_api_opinions, AI_API_OPINIONS_TEST_FILE)
	damaged.load()
	TEST_ASSERT_EQUAL(length(damaged.scores), 0, "A damaged file must load as empty.")
	fdel(AI_API_OPINIONS_TEST_FILE)

#undef AI_API_OPINIONS_TEST_FILE

/// Base of the tests that run opinion_mark and opinion_list. Swaps in a store that is never saved, and puts the real one back.
/datum/unit_test/ai_api_opinion_tools
	abstract_type = /datum/unit_test/ai_api_opinion_tools
	/// The store of the real game, put back when the test ends.
	var/datum/ai_api_opinions/real_store
	/// The store the tools write to during the test.
	var/datum/ai_api_opinions/test_store
	/// The AI of the test.
	var/mob/living/silicon/ai/ai
	/// A person named so the tools find them.
	var/mob/living/carbon/human/marked
	/// Brains made by the test, let go of their pawn when it ends.
	var/list/datum/ai_api_brain/brains = list()

/datum/unit_test/ai_api_opinion_tools/Run()
	real_store = GLOB.ai_api_opinions
	test_store = new /datum/ai_api_opinions
	GLOB.ai_api_opinions = test_store
	ai = allocate_ai_api_test_ai()
	marked = allocate(/mob/living/carbon/human/consistent, get_turf(ai.eyeobj || ai))
	marked.fully_replace_character_name(marked.real_name, "Test Marked")

/datum/unit_test/ai_api_opinion_tools/Destroy()
	for(var/datum/ai_api_brain/brain as anything in brains)
		brain.pawn = null
	ai?.ai_api_brain = null
	brains = null
	GLOB.ai_api_opinions = real_store
	test_store = null
	return ..()

/// Returns a new brain of a type that plays a pawn.
/datum/unit_test/ai_api_opinion_tools/proc/make_brain(brain_type, mob/living/silicon/pawn)
	var/datum/ai_api_brain/brain = allocate(brain_type)
	brain.pawn = pawn
	brains += brain
	return brain

/// Returns the result of an opinion_mark call by a brain.
/datum/unit_test/ai_api_opinion_tools/proc/mark(datum/ai_api_brain/brain, person, feeling, reason)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/datum/ai_api_tool/opinion_mark/tool = new
	return tool.execute(brain, list("person" = person, "feeling" = feeling, "reason" = reason))

/// Checks that marking steps the score up and down by the fixed step, clamps, and keeps the latest reason.
/datum/unit_test/ai_api_opinion_tools/marking

/datum/unit_test/ai_api_opinion_tools/marking/Run()
	..()
	var/datum/ai_api_brain/ai/brain = make_brain(/datum/ai_api_brain/ai, ai)
	var/datum/ai_api_tool_result/liked = mark(brain, "test marked", AI_API_OPINION_MARK_LIKE, "thanked me")
	TEST_ASSERT(!liked.is_error, "Marking a person by a lowercase name must work: [liked.text]")
	TEST_ASSERT_EQUAL(test_store.get_score("Test Marked"), AI_API_OPINION_MARK_STEP, "Like must step up by the fixed step.")
	mark(brain, "Test Marked", AI_API_OPINION_MARK_DISLIKE, "rude")
	mark(brain, "Test Marked", AI_API_OPINION_MARK_DISLIKE, "asked me to break a law")
	TEST_ASSERT_EQUAL(test_store.get_score("Test Marked"), -AI_API_OPINION_MARK_STEP, "Dislike must step down by the fixed step.")
	TEST_ASSERT_EQUAL(test_store.get_reasons("Test Marked")[3][2], "asked me to break a law", "The latest reason must be kept.")
	for(var/i in 1 to AI_API_OPINION_MAX * 2)
		mark(brain, "Test Marked", AI_API_OPINION_MARK_LIKE, "very kind")
	TEST_ASSERT_EQUAL(test_store.get_score("Test Marked"), AI_API_OPINION_MAX, "Marks must clamp at the maximum.")
	for(var/i in 1 to AI_API_OPINION_MAX * 2)
		mark(brain, "Test Marked", AI_API_OPINION_MARK_DISLIKE, "very rude")
	TEST_ASSERT_EQUAL(test_store.get_score("Test Marked"), AI_API_OPINION_MIN, "Marks must clamp at the minimum.")

/// Checks that a cyborg's mark lands in its AI's store, and a cyborg without an AI keeps its own.
/datum/unit_test/ai_api_opinion_tools/cyborg_store

/datum/unit_test/ai_api_opinion_tools/cyborg_store/Run()
	..()
	var/mob/living/silicon/robot/linked = allocate(/mob/living/silicon/robot, get_turf(marked))
	var/mob/living/silicon/robot/alone = allocate(/mob/living/silicon/robot, get_turf(marked))
	linked.connected_ai = ai
	alone.set_connected_ai(null)
	ai.ai_api_brain = make_brain(/datum/ai_api_brain/ai, ai)
	var/datum/ai_api_brain/cyborg/linked_brain = make_brain(/datum/ai_api_brain/cyborg, linked)
	var/datum/ai_api_brain/cyborg/alone_brain = make_brain(/datum/ai_api_brain/cyborg, alone)
	mark(linked_brain, "Test Marked", AI_API_OPINION_MARK_LIKE, "fixed me")
	TEST_ASSERT_EQUAL(test_store.get_score("Test Marked"), AI_API_OPINION_MARK_STEP, "A linked cyborg's mark must reach the AI's store.")
	mark(alone_brain, "Test Marked", AI_API_OPINION_MARK_DISLIKE, "shoved me")
	TEST_ASSERT_EQUAL(test_store.get_score("Test Marked"), AI_API_OPINION_MARK_STEP, "A cyborg without an AI must not touch the AI's store.")
	TEST_ASSERT_EQUAL(alone_brain.own_opinions.get_score("Test Marked"), -AI_API_OPINION_MARK_STEP, "A cyborg without an AI keeps its own opinions.")

/// Checks that opinion_list orders by score, filters by side, and respects the count.
/datum/unit_test/ai_api_opinion_tools/listing

/datum/unit_test/ai_api_opinion_tools/listing/Run()
	..()
	var/datum/ai_api_brain/ai/brain = make_brain(/datum/ai_api_brain/ai, ai)
	test_store.set_score("Low Like", 2, "ok")
	test_store.set_score("High Like", 8, "great")
	test_store.set_score("Mild Hate", -3, "rude")
	test_store.set_score("Deep Hate", -9, "attacked me")
	var/datum/ai_api_tool/opinion_list/tool = new
	var/datum/ai_api_tool_result/liked = tool.execute(brain, list("which" = AI_API_OPINION_WHICH_LIKED))
	TEST_ASSERT(findtext(liked.text, "High Like") && findtext(liked.text, "High Like") < findtext(liked.text, "Low Like"), "The most liked must come first.")
	TEST_ASSERT(!findtext(liked.text, "Deep Hate") && findtext(liked.text, "great"), "Liked must hold only liked people, with the latest reason.")
	var/datum/ai_api_tool_result/disliked = tool.execute(brain, list("which" = AI_API_OPINION_WHICH_DISLIKED, "count" = 1))
	TEST_ASSERT(findtext(disliked.text, "Deep Hate") && !findtext(disliked.text, "Mild Hate"), "Count 1 must give only the most disliked.")
	var/datum/ai_api_tool_result/everyone = tool.execute(brain, list("which" = AI_API_OPINION_WHICH_ALL))
	TEST_ASSERT(findtext(everyone.text, "Low Like") && findtext(everyone.text, "Mild Hate"), "All must show both sides.")

/// Checks that bad arguments are refused with an error that says how to fix them.
/datum/unit_test/ai_api_opinion_tools/bad_arguments

/datum/unit_test/ai_api_opinion_tools/bad_arguments/Run()
	..()
	var/datum/ai_api_brain/ai/brain = make_brain(/datum/ai_api_brain/ai, ai)
	TEST_ASSERT(mark(brain, "Test Marked", "adore", "x").is_error, "An unknown feeling must be refused.")
	TEST_ASSERT(mark(brain, "Test Marked", AI_API_OPINION_MARK_LIKE, "").is_error, "An empty reason must be refused.")
	TEST_ASSERT(mark(brain, "Test Marked", AI_API_OPINION_MARK_LIKE, "   ").is_error, "A blank reason must be refused.")
	TEST_ASSERT(mark(brain, "Test Marked", AI_API_OPINION_MARK_LIKE, repeat_string(AI_API_OPINION_MAX_REASON_LENGTH + 1, "x")).is_error, "A reason that is too long must be refused.")
	TEST_ASSERT(mark(brain, "Nobody Here", AI_API_OPINION_MARK_LIKE, "x").is_error, "A person who is not known must be refused, never looked up.")
	TEST_ASSERT(mark(brain, 5, AI_API_OPINION_MARK_LIKE, "x").is_error, "A person that is not text must be refused.")
	TEST_ASSERT(mark(null, "Test Marked", AI_API_OPINION_MARK_LIKE, "x").is_error, "A call without a brain must be refused.")
	TEST_ASSERT_EQUAL(length(test_store.scores), 0, "Refused marks must leave no trace.")
	var/datum/ai_api_tool/opinion_list/tool = new
	TEST_ASSERT(tool.execute(brain, list("which" = "everybody")).is_error, "An unknown which must be refused.")
	TEST_ASSERT(tool.execute(brain, list("which" = AI_API_OPINION_WHICH_ALL, "count" = AI_API_OPINION_LIST_MAX + 1)).is_error, "A count above the maximum must be refused.")

/// Checks that the front desk has both tools and is never refused them, and that the planner has them too.
/datum/unit_test/ai_api_opinion_tools/front_desk_access

/datum/unit_test/ai_api_opinion_tools/front_desk_access/Run()
	..()
	var/list/pair = ai_api_tiers_test_pair(ai)
	var/datum/ai_api_brain/ai/front_desk = pair[1]
	var/datum/ai_api_brain/ai/planner/planner = pair[2]
	for(var/tool_name in list("opinion_mark", "opinion_list"))
		TEST_ASSERT(front_desk.tools_by_name[tool_name], "The front desk must have [tool_name].")
		TEST_ASSERT(planner.tools_by_name[tool_name], "The planner must have [tool_name].")
	var/list/mark_input = list("person" = "Test Marked", "feeling" = AI_API_OPINION_MARK_LIKE, "reason" = "thanked me")
	var/list/list_input = list("which" = AI_API_OPINION_WHICH_ALL)
	TEST_ASSERT_NULL(front_desk.get_tier_refusal("opinion_mark", mark_input), "The front desk must not be refused opinion_mark.")
	TEST_ASSERT_NULL(front_desk.get_tier_refusal("opinion_list", list_input), "The front desk must not be refused opinion_list.")
	var/datum/ai_api_tool_result/marked_result = front_desk.tools_by_name["opinion_mark"].execute(front_desk, mark_input)
	TEST_ASSERT(!marked_result.is_error, "The front desk must be able to mark: [marked_result.text]")
	var/datum/ai_api_tool_result/listed = front_desk.tools_by_name["opinion_list"].execute(front_desk, list_input)
	TEST_ASSERT(!listed.is_error, "The front desk must be able to list: [listed.text]")
	ai_api_tiers_test_release(front_desk, planner)
