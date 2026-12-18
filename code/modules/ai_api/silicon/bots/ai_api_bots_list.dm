/// Lists the bots the AI can control.
/datum/ai_api_tool/awareness/bots/bot_list
	name = "bot_list"
	description = "List the bots you can control wirelessly, as the Access Robot Control window does: id, type, on or off, what it is doing, area. Use the id with bot_command. For a bot's own settings (arrest modes, thresholds) use open_interface on it."

/datum/ai_api_tool/awareness/bots/bot_list/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error("You have no AI body.")
	var/problem = get_bot_problem(ai)
	if(problem)
		return error(problem)
	var/list/controllable = get_controllable(ai)
	if(!length(controllable))
		return success("No controllable bots on this level.")
	var/list/lines = list()
	for(var/id in controllable)
		if(length(lines) >= AI_API_BOT_MAX_LISTED)
			lines += "...and [length(controllable) - length(lines)] more."
			break
		lines += describe_bot(id, controllable[id], ai)
	return success(lines.Join("\n"))

/// Returns the line about one bot.
/datum/ai_api_tool/awareness/bots/bot_list/proc/describe_bot(id, mob/living/simple_animal/bot/bot, mob/living/silicon/ai/ai)
	var/list/details = list(bot.model || "bot", bot.on ? "on" : "off", describe_bot_mode(bot), "in [get_area_name(bot, TRUE)]")
	if(bot.calling_ai == ai)
		details += "answering your call"
	else if(bot.on && bot.mode != BOT_IDLE)
		details += "busy"
	return "[id]: [details.Join(", ")]"
