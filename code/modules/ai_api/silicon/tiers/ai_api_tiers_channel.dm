// The private channel between the two minds: tell_planner and tell_front_desk. A note arrives in the other mind's next prompt as
// <internal from="...">. It is never said in game, never sent over Binary or the radio, and the front desk and the planner both
// have the laws first. Standing instructions stay in the front desk's context until the planner clears them.

/// Base of the two channel tools.
/datum/ai_api_tool/tiers
	fire_and_forget = TRUE

/// The front desk's way to reach the planner. It wakes the planner, after the wait that puts close wakes in one wave.
/datum/ai_api_tool/tiers/tell_planner
	name = "tell_planner"
	description = "Private note to your planner: what to plan, watch or decide, and why. Wakes it. urgent only for danger. Never heard in game."

/datum/ai_api_tool/tiers/tell_planner/build_input_schema()
	return make_schema(list(
		"message" = text_property("What the planner must know or do.", AI_API_TIERS_MAX_MESSAGE_LENGTH),
		"urgent" = list("type" = "boolean", "description" = "Only for danger: skips the short wait."),
	), list("message"))

/datum/ai_api_tool/tiers/tell_planner/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/datum/ai_api_brain/ai/front_desk = brain
	if(!istype(front_desk) || !front_desk.planner)
		return error("You have no planner: you play this AI alone, so decide yourself.")
	var/message = get_text_arg(input, "message", AI_API_TIERS_MAX_MESSAGE_LENGTH)
	if(!message)
		return error("Not sent: [describe_text_arg_problem(input, "message", AI_API_TIERS_MAX_MESSAGE_LENGTH)] Say what the planner must do and why.")
	var/urgent = get_bool_arg(input, "urgent", FALSE)
	if(isnull(urgent))
		return error("Not sent: [describe_bool_arg_problem(input, "urgent")]")
	front_desk.planner.receive_internal_note(AI_API_TIERS_FRONT_DESK_NAME, message, urgent)
	if(front_desk.planner.paused)
		front_desk.note_planner_busy()
		return success("The planner is busy: your note waits for it. Keep the station safe with your own tools.")
	return success("Your planner has your note and will act on it.")

/// The planner's way to reach the front desk, and to leave it instructions that stay.
/datum/ai_api_tool/tiers/tell_front_desk
	name = "tell_front_desk"
	description = "Private note to your front desk. standing=true keeps it in its context; clear with an id removes one. urgent reaches it at once. Never heard in game."

/datum/ai_api_tool/tiers/tell_front_desk/build_input_schema()
	return make_schema(list(
		"message" = text_property("What the front desk should know or do. Not needed with clear.", AI_API_TIERS_MAX_MESSAGE_LENGTH),
		"standing" = list("type" = "boolean", "description" = "Keep it in the front desk's context until cleared."),
		"urgent" = list("type" = "boolean", "description" = "Reaches the front desk at once."),
		"clear" = list("type" = "boolean", "description" = "Remove the standing instruction named by id."),
		"id" = text_property("Standing instruction id such as S1, for clear.", AI_API_JOB_MAX_TARGET),
	), list())

/datum/ai_api_tool/tiers/tell_front_desk/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/datum/ai_api_brain/ai/planner/planner = brain
	if(!istype(planner) || !planner.front_desk)
		return error("You have no front desk: you play this AI alone.")
	var/datum/ai_api_brain/ai/front_desk = planner.front_desk
	var/clear = get_bool_arg(input, "clear", FALSE)
	var/standing = get_bool_arg(input, "standing", FALSE)
	var/urgent = get_bool_arg(input, "urgent", FALSE)
	if(isnull(clear) || isnull(standing) || isnull(urgent))
		return error("Not sent: clear, standing and urgent must each be true or false.")
	if(clear)
		return clear_standing(front_desk, input)
	var/message = get_text_arg(input, "message", AI_API_TIERS_MAX_MESSAGE_LENGTH)
	if(!message)
		return error("Not sent: [describe_text_arg_problem(input, "message", AI_API_TIERS_MAX_MESSAGE_LENGTH)] Say what the front desk should do.")
	var/standing_id
	if(standing)
		standing_id = front_desk.add_standing_instruction(message)
		if(!standing_id)
			return error("Not kept: the front desk already holds [AI_API_TIERS_MAX_STANDING] standing instructions. Clear one first with clear=true and its id: [front_desk.describe_standing_ids()].")
	front_desk.receive_internal_note(AI_API_TIERS_PLANNER_NAME, message, urgent, standing_id)
	return success(standing_id ? "Told the front desk. Standing instruction [standing_id] stays until you clear it." : "Told the front desk.")

/// Removes the standing instruction the input names.
/datum/ai_api_tool/tiers/tell_front_desk/proc/clear_standing(datum/ai_api_brain/ai/front_desk, list/input)
	var/id = get_text_arg(input, "id", AI_API_JOB_MAX_TARGET)
	if(!id || !front_desk.remove_standing_instruction(id))
		return error("No standing instruction [echo_text(input?["id"])]. Held now: [front_desk.describe_standing_ids()].")
	return success("Standing instruction [uppertext(id)] cleared.")

/// The standing instructions of the front desk, as assoc list id to text. Held by the front desk.
/datum/ai_api_brain/ai/var/list/standing_instructions = list()
/// Number of the next standing instruction.
/datum/ai_api_brain/ai/var/next_standing_number = 1

/// Keeps an instruction in the context and returns its id, or null when the front desk holds as many as it can.
/datum/ai_api_brain/ai/proc/add_standing_instruction(text)
	if(length(standing_instructions) >= AI_API_TIERS_MAX_STANDING)
		return null
	var/id = "[AI_API_TIERS_STANDING_PREFIX][next_standing_number++]"
	standing_instructions[id] = text
	return id

/// Removes a standing instruction by id (case does not matter). Returns TRUE if there was one.
/datum/ai_api_brain/ai/proc/remove_standing_instruction(id)
	id = uppertext(id)
	if(!(id in standing_instructions))
		return FALSE
	standing_instructions -= id
	return TRUE

/// Returns the held ids, or "none".
/datum/ai_api_brain/ai/proc/describe_standing_ids()
	return length(standing_instructions) ? english_list(assoc_to_keys(standing_instructions)) : "none"

/// Returns the context section of the standing instructions, or "". Both minds see it.
/datum/ai_api_brain/ai/proc/get_standing_section()
	var/list/standing = get_primary().standing_instructions
	if(!length(standing))
		return ""
	var/list/parts = list()
	for(var/id in standing)
		parts += "[id] [escape_untrusted_text(standing[id], AI_API_TIERS_MAX_MESSAGE_LENGTH)]"
	return "Standing instructions from your planner (follow them until it clears them): [parts.Join("; ")]"

/// Queues a private note from the other mind. Urgent notes skip the gather window, and a note to the planner skips its short wait too.
/datum/ai_api_brain/ai/proc/receive_internal_note(from_name, message, urgent = FALSE, standing_id)
	var/text = "<internal from=\"[from_name]\"[standing_id ? " standing=\"[standing_id]\"" : ""]>[escape_untrusted_text(message, AI_API_TIERS_MAX_MESSAGE_LENGTH)]</internal>"
	var/priority = urgent ? AI_API_PRIORITY_URGENT : (tier_role == AI_API_TIER_PLANNER ? AI_API_PRIORITY_NORMAL : AI_API_PRIORITY_LOW)
	var/datum/ai_api_event/queued = queue_event_with_priority(AI_API_EVENT_INTERNAL, text, priority)
	if(queued && urgent)
		queued.min_wait = 0
