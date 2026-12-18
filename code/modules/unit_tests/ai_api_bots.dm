/// Spawns an AI with a brain pointed at it, and a bot beside it, for the bot control tests.
/datum/unit_test/ai_api_bots_base
	abstract_type = /datum/unit_test/ai_api_bots_base
	/// The AI the tools act as.
	var/mob/living/silicon/ai/ai
	/// The brain that plays it.
	var/datum/ai_api_brain/ai/brain
	/// A bot on the AI's level.
	var/mob/living/simple_animal/bot/bot

/datum/unit_test/ai_api_bots_base/Run()
	ai = allocate(/mob/living/silicon/ai, run_loc_floor_bottom_left)
	brain = allocate(/datum/ai_api_brain/ai)
	brain.pawn = ai
	bot = allocate(/mob/living/simple_animal/bot/cleanbot, run_loc_floor_bottom_left)

/datum/unit_test/ai_api_bots_base/Destroy()
	// The brain must not try to detach from a pawn it never attached to.
	brain?.pawn = null
	return ..()

/// Checks that an unknown bot id or command is rejected.
/datum/unit_test/ai_api_bots_base/rejects_unknown

/datum/unit_test/ai_api_bots_base/rejects_unknown/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/bots/bot_command/tool = allocate(/datum/ai_api_tool/awareness/bots/bot_command)
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("bot" = "zzz no such bot", "command" = AI_API_BOT_COMMAND_TURN_OFF))
	TEST_ASSERT(result.is_error, "bot_command must reject an unknown bot id.")
	result = tool.execute(brain, list("bot" = "anything", "command" = "self_destruct"))
	TEST_ASSERT(result.is_error, "bot_command must reject an unknown command.")
	result = tool.execute(brain, list("command" = AI_API_BOT_COMMAND_STOP))
	TEST_ASSERT(result.is_error, "bot_command must reject a missing bot id.")

/// Checks that a summon with no valid destination fails and leaves the bot alone.
/datum/unit_test/ai_api_bots_base/summon_no_destination

/datum/unit_test/ai_api_bots_base/summon_no_destination/Run()
	. = ..()
	var/datum/ai_api_tool/awareness/bots/bot_command/tool = allocate(/datum/ai_api_tool/awareness/bots/bot_command)
	var/datum/ai_api_tool/awareness/bots/bot_list/lister = allocate(/datum/ai_api_tool/awareness/bots/bot_list)
	var/list/controllable = lister.get_controllable(ai)
	if(!length(controllable))
		return
	var/id = controllable[1]
	var/datum/ai_api_tool_result/result = tool.execute(brain, list("bot" = id, "command" = AI_API_BOT_COMMAND_SUMMON))
	TEST_ASSERT(result.is_error, "summon must need a destination.")
	result = tool.execute(brain, list("bot" = id, "command" = AI_API_BOT_COMMAND_SUMMON, "destination" = "zzz no such place"))
	TEST_ASSERT(result.is_error, "summon must reject a destination that matches nothing.")
	TEST_ASSERT_NULL(bot.calling_ai, "A failed summon must not link the bot to the AI.")
