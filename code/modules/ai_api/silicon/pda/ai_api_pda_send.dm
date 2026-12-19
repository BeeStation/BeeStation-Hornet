/// Lets the AI and the Claude cyborgs send a private message through the game's own messenger app, the way a player's PDA does.
/datum/ai_api_tool/silicon_speech/pda_send
	name = "pda_send"
	description = "Send a private PDA message to one person from the messenger list. Replies arrive as pda events. Keep it short."
	fire_and_forget = TRUE

/// Returns the input schema of this tool.
/datum/ai_api_tool/silicon_speech/pda_send/build_input_schema()
	return make_schema(
		list(
			"recipient" = text_property("Name from the messenger list; add (Job) if two share a name.", AI_API_NAME_MAX_LENGTH),
			"message" = text_property("What to send.", AI_API_PDA_MAX_LENGTH),
		),
		list("recipient", "message"),
	)

/datum/ai_api_tool/silicon_speech/pda_send/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/datum/ai_api_brain/silicon/silicon_brain = get_silicon_brain(brain)
	if(!silicon_brain)
		return error("You are not playing a silicon body, so you have no messenger.")
	var/mob/living/silicon/sender = silicon_brain.pawn
	var/datum/computer_file/program/messenger/app = ai_api_ensure_messenger(sender)
	var/problem = get_sender_problem(sender, app)
	if(problem)
		return error(problem)
	var/message = get_clean_message(input)
	if(!length(message))
		return error("Nothing was sent: [describe_text_arg_problem(input, "message", AI_API_PDA_MAX_LENGTH)] Give a short message of at most [AI_API_PDA_MAX_LENGTH] characters.")
	if(OOC_FILTER_CHECK(message))
		return error("Nothing was sent: your message contains words the server filters. Reword it without them.")
	var/list/targets = ai_api_pda_targets(app)
	var/obj/item/modular_computer/target = find_target(targets, input)
	if(!istype(target))
		return error(target)
	problem = ai_api_pda_get_receiving_problem(target)
	if(problem)
		return error(problem)
	if(!app.send_message(sender, list(target), message_text = html_encode(message)))
		return error(AI_API_PDA_NOT_SENT_TEXT)
	var/label = ai_api_pda_label(target)
	silicon_brain.add_listener(target.saved_identification)
	log_say(silicon_brain, replacetext(AI_API_PDA_LOG_PLACE, "%s", label), message)
	return success("Sent to [label].")

/// Returns the reason the silicon cannot send a message right now, or null if it can.
/datum/ai_api_tool/silicon_speech/pda_send/proc/get_sender_problem(mob/living/silicon/sender, datum/computer_file/program/messenger/app)
	if(sender.incapacitated)
		return AI_API_PDA_INCAPACITATED_TEXT
	var/mob/living/silicon/robot/borg = sender
	if(istype(borg) && (!borg.cell || borg.cell.charge <= 0))
		return AI_API_BORG_NO_CHARGE_TEXT
	if(!app)
		return AI_API_PDA_NO_MESSENGER_TEXT
	if(!app.sending_and_receiving)
		return AI_API_PDA_SENDING_OFF_TEXT
	if(app.last_text && world.time < app.last_text + AI_API_PDA_MIN_GAP)
		return AI_API_PDA_TOO_SOON_TEXT
	return null

/// Returns the message argument without line breaks, or "" if it is missing, empty or too long.
/datum/ai_api_tool/silicon_speech/pda_send/proc/get_clean_message(list/input)
	var/message = get_text_arg(input, "message", AI_API_PDA_MAX_LENGTH)
	if(!message)
		return ""
	return trim(replacetext(replacetext(message, "\n", " "), "\t", " "))

/// Returns the device the recipient argument names, or the text of the problem with it.
/datum/ai_api_tool/silicon_speech/pda_send/proc/find_target(list/targets, list/input)
	var/query = get_text_arg(input, "recipient", AI_API_NAME_MAX_LENGTH)
	if(!query)
		return "Nobody was named: [describe_text_arg_problem(input, "recipient", AI_API_NAME_MAX_LENGTH)] You can reach: [ai_api_pda_describe_labels(assoc_to_keys(targets))]."
	var/list/matches = ai_api_pda_match_labels(targets, query)
	if(length(matches) > 1)
		return "[echo_text(query)] fits several people: [ai_api_pda_describe_labels(matches)]. Give recipient the full name with the job."
	if(!length(matches))
		return "Nobody in the messenger list is named [echo_text(query)]. You can reach: [ai_api_pda_describe_labels(assoc_to_keys(targets))]."
	return targets[matches[1]]
