/// Gives a bot an order, through the same procs the robot control window and bot panel use.
/datum/ai_api_tool/awareness/bots/bot_command
	name = "bot_command"
	description = "Order a bot from bot_list. summon needs a destination. go_home is MULEs only. stop cancels your summon. Reports the bot's answer."

/datum/ai_api_tool/awareness/bots/bot_command/build_input_schema()
	return make_schema(list(
		"bot" = text_property("Bot id from bot_list.", AI_API_BOT_MAX_QUERY_LENGTH),
		"command" = choice_property("Order.", AI_API_BOT_COMMANDS),
		"destination" = text_property("Summon only: \"camera\" (your eye's tile), a thing in view, or an area.", AI_API_BOT_MAX_QUERY_LENGTH),
	), list("bot", "command"))

/datum/ai_api_tool/awareness/bots/bot_command/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/ai/ai = get_ai(brain)
	if(!ai)
		return error("You have no AI body.")
	var/problem = get_bot_problem(ai)
	if(problem)
		return error(problem)
	var/query = get_text_arg(input, "bot", AI_API_BOT_MAX_QUERY_LENGTH)
	if(!query)
		return error("\"bot\" is missing, empty or too long. Give a bot id exactly as listed by bot_list.")
	var/command = get_choice_arg(input, "command", AI_API_BOT_COMMANDS)
	if(!command)
		return error("\"command\" is missing or unknown. Use one of: [english_list(AI_API_BOT_COMMANDS)].")
	var/mob/living/simple_animal/bot/bot = find_bot(ai, query)
	if(istype(bot, /datum/ai_api_tool_result))
		return get_cyborg_mistake(query) || bot
	if(command == AI_API_BOT_COMMAND_SUMMON)
		return summon(ai, bot, get_text_arg(input, "destination", AI_API_BOT_MAX_QUERY_LENGTH))
	return run_panel_command(ai, bot, command)

/// Returns an error if the query names a cyborg, since cyborgs are not bots, or null if it names none.
/datum/ai_api_tool/awareness/bots/bot_command/proc/get_cyborg_mistake(query)
	var/list/cyborg_names = list()
	for(var/mob/living/silicon/robot/cyborg as anything in GLOB.cyborg_list)
		cyborg_names[cyborg.real_name] = list()
	var/list/matches = ai_api_match_binary_targets(cyborg_names, query)
	if(!length(matches))
		return null
	return error("[echo_text(query)] is a cyborg, not a bot, so bot_command cannot move it. Give it a job with assign_job, or tell it what to do with say_radio on Binary with \"to\" set to [ai_api_describe_binary_names(matches)].")

/// Sends the bot to the destination the way a waypoint click does: remember the bot, then call_bot.
/datum/ai_api_tool/awareness/bots/bot_command/proc/summon(mob/living/silicon/ai/ai, mob/living/simple_animal/bot/bot, destination)
	if(!destination)
		return error("summon needs \"destination\" (missing, empty or too long): \"[AI_API_BOT_DEST_CAMERA]\", the name of something in view, or an area name.")
	if(ai.call_bot_cooldown > world.time)
		return error("Your last call is still being processed. Wait a few seconds and try again.")
	if(bot.calling_ai && bot.calling_ai != ai)
		return error("[bot.name] is already answering another AI's call. Pick another bot or try later.")
	var/turf/target = resolve_destination(ai, destination)
	if(istype(target, /datum/ai_api_tool_result))
		return target
	ai.bot_ref = WEAKREF(bot)
	ai.call_bot(target)
	if(bot.calling_ai != ai)
		return error("[bot.name] did not accept the call: there may be no route to [get_area_name(target, TRUE)]. [bot.on ? "Try a closer, reachable destination." : "It is off: use turn_on first."]")
	return success("[bot.name] is on its way to [get_area_name(target, TRUE)], [max(length(bot.path) - 1, 0)] tiles.")

/// Runs a command that matches a button on the bot's own panel or the MULE controls.
/datum/ai_api_tool/awareness/bots/bot_command/proc/run_panel_command(mob/living/silicon/ai/ai, mob/living/simple_animal/bot/bot, command)
	if(bot.topic_denied(ai))
		return error("[bot.name] refuses your commands. Its wireless may be jammed or it may be hacked; use another bot.")
	switch(command)
		if(AI_API_BOT_COMMAND_TURN_ON)
			if(bot.on)
				return error("[bot.name] is already on. Give it another command.")
			if(!bot.boot_up_sequence())
				return error("[bot.name] cannot boot up right now. Its power or its panel may be at fault.")
			return success("[bot.name] is booting up.")
		if(AI_API_BOT_COMMAND_TURN_OFF)
			if(!bot.on)
				return error("[bot.name] is already off. Use turn_on to start it.")
			bot.turn_off()
			return success("[bot.name] is off.")
		if(AI_API_BOT_COMMAND_PATROL_ON, AI_API_BOT_COMMAND_PATROL_OFF)
			return set_patrol(bot, command == AI_API_BOT_COMMAND_PATROL_ON)
		if(AI_API_BOT_COMMAND_STOP)
			return stop(ai, bot)
		if(AI_API_BOT_COMMAND_GO_HOME)
			return go_home(ai, bot)
	return error("Unknown command. Use one of: [english_list(AI_API_BOT_COMMANDS)].")

/// Sets auto patrol the way the panel's patrol toggle does.
/datum/ai_api_tool/awareness/bots/bot_command/proc/set_patrol(mob/living/simple_animal/bot/bot, enable)
	if(!bot.on)
		return error("[bot.name] is off, so patrol cannot be changed. Use turn_on first.")
	if(!!bot.auto_patrol == enable)
		return error("[bot.name] already has patrol [enable ? "on" : "off"]. Nothing to change.")
	bot.auto_patrol = enable
	bot.bot_reset()
	return success("[bot.name] patrol is now [enable ? "on" : "off"].")

/// Cancels a call the AI made. The AI has no other way to halt a bot, so other bots are refused.
/datum/ai_api_tool/awareness/bots/bot_command/proc/stop(mob/living/silicon/ai/ai, mob/living/simple_animal/bot/bot)
	if(bot.calling_ai != ai)
		return error("[bot.name] is not answering your call. Use turn_off or patrol_off instead.")
	bot.bot_reset()
	return success("[bot.name] has stopped.")

/// Sends a MULE home, as the MULE controls do. No other bot has a home.
/datum/ai_api_tool/awareness/bots/bot_command/proc/go_home(mob/living/silicon/ai/ai, mob/living/simple_animal/bot/bot)
	if(!istype(bot, /mob/living/simple_animal/bot/mulebot))
		return error("[bot.name] is not a MULE, and only MULEs have a home. Use summon, patrol_on or turn_off instead.")
	bot.bot_control("home", ai, list())
	return success("[bot.name] was told to go home. It only goes if it is idle or delivering.")
