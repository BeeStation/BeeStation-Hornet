/// Names that no creature or camera has.
#define AI_API_AWARENESS_TEST_UNKNOWN "zzz no such thing"

/// Spawns an AI with a brain pointed at it for the awareness tests.
/datum/unit_test/ai_api_awareness_base
	abstract_type = /datum/unit_test/ai_api_awareness_base
	/// The AI the tools act as.
	var/mob/living/silicon/ai/ai
	/// The brain that plays it.
	var/datum/ai_api_brain/ai/brain

/datum/unit_test/ai_api_awareness_base/Run()
	ai = allocate(/mob/living/silicon/ai, run_loc_floor_bottom_left)
	brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = ai

/datum/unit_test/ai_api_awareness_base/Destroy()
	// The brain must not try to detach from a pawn it never attached to.
	brain?.pawn = null
	return ..()

/// Checks that camera_track rejects a name nobody has.
/datum/unit_test/ai_api_awareness_base/track_unknown

/datum/unit_test/ai_api_awareness_base/track_unknown/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/camera_track/tool = allocate(/datum/ai_api_tool/awareness/camera_track)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("name" = AI_API_AWARENESS_TEST_UNKNOWN))
	TEST_ASSERT(result.is_error, "camera_track must reject an unknown name.")
	TEST_ASSERT_NULL(ai.ai_tracking_target, "camera_track must not start tracking for an unknown name.")
	result = tool.execute(brain, list())
	TEST_ASSERT(result.is_error, "camera_track must reject a missing name.")

/// Checks that camera_goto rejects a camera or area that does not exist.
/datum/unit_test/ai_api_awareness_base/goto_unknown

/datum/unit_test/ai_api_awareness_base/goto_unknown/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/camera_goto/tool = allocate(/datum/ai_api_tool/awareness/camera_goto)
	var/turf/eye_turf = get_turf(ai.eyeobj)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("target" = AI_API_AWARENESS_TEST_UNKNOWN))
	TEST_ASSERT(result.is_error, "camera_goto must reject a nonexistent camera.")
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), eye_turf, "camera_goto must not move the eye when it rejects the target.")
	result = tool.execute(brain, list("target" = list("not", "text")))
	TEST_ASSERT(result.is_error, "camera_goto must reject a target that is not text.")

/// Checks that the candidate lists in errors are capped.
/datum/unit_test/ai_api_awareness_base/caps

/datum/unit_test/ai_api_awareness_base/caps/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/camera_track/tool = allocate(/datum/ai_api_tool/awareness/camera_track)
	var/list/names = list()
	for(var/i in 1 to AI_API_AWARE_MAX_CANDIDATES * 3)
		names += "camera [i]"
	var/text = tool.describe_candidates(names)
	TEST_ASSERT(!findtext(text, "camera [AI_API_AWARE_MAX_CANDIDATES + 1],"), "describe_candidates must stop at the candidate cap.")
	TEST_ASSERT(findtext(text, "[AI_API_AWARE_MAX_CANDIDATES * 2] more"), "describe_candidates must say how many names it left out.")
	var/list/matches = tool.find_matches(list("Atmospherics", "Atmospherics Storage", "Bridge"), "atmospherics")
	TEST_ASSERT_EQUAL(length(matches), 1, "An exact name, ignoring case, must beat longer names that start with it.")
	matches = tool.find_matches(list("Bridge", "Brig", "Cargo"), "br")
	TEST_ASSERT_EQUAL(length(matches), 2, "A prefix must match every name that starts with it.")

/// Checks that the tools refuse an AI that is not in its core.
/datum/unit_test/ai_api_awareness_base/carded

/datum/unit_test/ai_api_awareness_base/carded/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/sight/look/tool = allocate(/datum/ai_api_tool/awareness/sight/look)
	var/obj/item/aicard/card = allocate(/obj/item/aicard)
	ai.forceMove(card)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list())
	TEST_ASSERT(result.is_error, "look must refuse an AI that is carded.")

#undef AI_API_AWARENESS_TEST_UNKNOWN
