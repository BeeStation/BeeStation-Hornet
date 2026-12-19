/**
 * Shared code of the tools that let the AI control bots.
 *
 * Uses the same bot filter as the player's Access Robot Control window (/datum/robot_control).
 * Not offered to the model itself, only its subtypes are.
 */
/datum/ai_api_tool/awareness/bots

/// Returns why the AI cannot control bots right now, or null if it can. Wireless control needs no camera eye.
/datum/ai_api_tool/awareness/bots/proc/get_bot_problem(mob/living/silicon/ai/ai)
	var/problem = get_problem(ai, FALSE)
	if(problem)
		return problem
	if(ai.control_disabled)
		return "Wireless control is disabled."
	return null

/// Returns the bots the AI may control as an assoc list of id ("name (index)") to bot, sorted by name. Same z-level and remote control filter as the robot control window.
/datum/ai_api_tool/awareness/bots/proc/get_controllable(mob/living/silicon/ai/ai)
	var/list/controllable = list()
	var/turf/ai_turf = get_turf(ai)
	if(!ai_turf)
		return controllable
	var/list/eligible = list()
	for(var/mob/living/simple_animal/bot/bot as anything in GLOB.bots_list)
		if(bot.z != ai_turf.z || bot.remote_disabled)
			continue
		eligible += bot
	var/index = 0
	for(var/mob/living/simple_animal/bot/bot as anything in sort_names(eligible))
		index++
		controllable["[strip_markup(bot.name)] ([index])"] = bot
	return controllable

/// Returns the bot the model named, or an error result if the id matches no bot or several. Check with istype(, /datum/ai_api_tool_result).
/datum/ai_api_tool/awareness/bots/proc/find_bot(mob/living/silicon/ai/ai, query)
	var/list/controllable = get_controllable(ai)
	var/list/matches = find_matches(assoc_to_keys(controllable), query)
	if(!length(matches))
		return error("No bot you can control is called \"[query]\". Use bot_list for the ids.")
	if(length(matches) > 1)
		return error("\"[query]\" matches several bots: [describe_candidates(matches)]. Use the full id from bot_list.")
	return controllable[matches[1]]

/// Returns what the bot is doing, in words, without markup.
/datum/ai_api_tool/awareness/bots/proc/describe_bot_mode(mob/living/simple_animal/bot/bot)
	return strip_markup(bot.get_mode_ui())
