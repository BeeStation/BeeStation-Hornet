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
		present[lowertext(entry)] = TRUE
	TEST_ASSERT_EQUAL(opinions.get_context_text(present), "[AI_API_OPINION_LINE_AI] liked B +9 and C +6; disliked E -9 and F -6.", "Only the top two of each side must be shown, strongest first.")
	var/datum/ai_api_opinions/only_kind = allocate(/datum/ai_api_opinions)
	only_kind.set_score("Kind", 5, "thanked you")
	TEST_ASSERT_EQUAL(only_kind.get_context_text(list("kind" = TRUE)), "[AI_API_OPINION_LINE_AI] liked Kind +5.", "An empty side must not appear.")

/// Checks that repairing a damaged silicon earns favour, only with a repair tool, out of combat mode and when there is damage.
/datum/unit_test/ai_api_opinions_repair

/datum/unit_test/ai_api_opinions_repair/Run()
	var/datum/ai_api_opinions/opinions = allocate(/datum/ai_api_opinions)
	var/mob/living/carbon/human/helper = allocate(/mob/living/carbon/human)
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
	var/mob/living/carbon/human/culprit = allocate(/mob/living/carbon/human)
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
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human)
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
