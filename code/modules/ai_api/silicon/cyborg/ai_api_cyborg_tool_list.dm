/// Lets the AI see which cyborgs are connected to it and in what state.
/datum/ai_api_tool/cyborg_list
	name = "cyborg_list"
	description = "List the cyborgs connected to you: name, module, health, charge, area, whether locked down, and who controls each (a player, Claude or nobody). Order Claude cyborgs on AI Private by name; they answer there."

/datum/ai_api_tool/cyborg_list/execute(datum/ai_api_brain/brain, list/input)
	var/datum/ai_api_brain/ai/ai_brain = brain
	if(!istype(ai_brain) || !istype(ai_brain.pawn, /mob/living/silicon/ai))
		return error("This tool is only for AIs; you are not playing an AI body. Cyborgs cannot list other cyborgs.")
	var/mob/living/silicon/ai/ai = ai_brain.pawn
	if(!length(ai.connected_robots))
		return success("You have no connected cyborgs.")
	var/list/lines = list()
	for(var/mob/living/silicon/robot/cyborg as anything in ai.connected_robots)
		if(length(lines) >= AI_API_CYBORG_MAX_LISTED)
			lines += "...and [length(ai.connected_robots) - length(lines)] more."
			break
		lines += describe_cyborg(ai_brain, cyborg)
	return success(lines.Join("\n"))

/// Returns the line about one cyborg.
/datum/ai_api_tool/cyborg_list/proc/describe_cyborg(datum/ai_api_brain/ai/ai_brain, mob/living/silicon/robot/cyborg)
	var/name_text = ai_brain.escape_untrusted_text(cyborg.real_name, AI_API_SILICON_MAX_NAME_LENGTH)
	var/model_text = cyborg.model ? ai_brain.escape_untrusted_text(cyborg.model.name, AI_API_SILICON_MAX_NAME_LENGTH) : "no module"
	var/health_percent = cyborg.maxHealth ? round(100 * cyborg.health / cyborg.maxHealth) : 0
	var/charge_percent = cyborg.cell?.maxcharge ? round(100 * cyborg.cell.charge / cyborg.cell.maxcharge) : 0
	var/status = cyborg.stat == DEAD ? "DEAD" : "[health_percent]% health, [charge_percent]% charge"
	var/area_text = ai_brain.escape_untrusted_text(get_area_name(cyborg, TRUE), AI_API_SILICON_MAX_NAME_LENGTH)
	return "[name_text]: [model_text], [status], in [area_text], [cyborg.lockcharge ? "locked down" : "not locked down"], controlled by [get_controller_text(cyborg)]"

/// Returns who controls the cyborg.
/datum/ai_api_tool/cyborg_list/proc/get_controller_text(mob/living/silicon/robot/cyborg)
	if(cyborg.client)
		return AI_API_CYBORG_CONTROL_PLAYER
	return cyborg.ai_api_brain ? AI_API_CYBORG_CONTROL_CLAUDE : AI_API_CYBORG_CONTROL_NONE

/// Returns the system prompt snippet that tells the AI its cyborgs may be Claude subagents.
/datum/ai_api_brain/ai/proc/get_cyborg_prompt()
	return AI_API_CYBORG_AI_PROMPT
