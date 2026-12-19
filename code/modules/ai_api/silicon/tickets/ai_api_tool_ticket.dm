/// Base of the help ticket tools. Not registered itself.
/datum/ai_api_tool/ticket

/// Opens a ticket for the brain after the limits are checked, and returns the tool result.
/datum/ai_api_tool/ticket/proc/open_ticket(datum/ai_api_brain/brain, ticket_type, kind, text)
	var/problem = GLOB.ai_api_tickets.get_creation_problem(brain, ticket_type)
	if(problem)
		return error("Ticket not opened: [problem] Use check_help_tickets to see its state and any reply.")
	var/datum/ai_api_ticket/ticket = GLOB.ai_api_tickets.create(brain, ticket_type, kind, text)
	var/staff_count = ticket.notify_staff(brain)
	SSai_api.log_activity(brain.source_name, AI_API_ACTIVITY_CONTROL, "Opened [ticket.get_type_name()] ticket #[ticket.id][kind ? " ([kind])" : ""]: [text]")
	if(!staff_count)
		return success("Ticket #[ticket.id] was opened, but no staff who can answer it are online right now. It stays open for [DisplayTimeText(AI_API_TICKET_EXPIRY)]. Carry on with your duties.")
	return success("Ticket #[ticket.id] sent to [staff_count] staff. Any reply arrives as a staff message. Carry on with your duties meanwhile.")

/// Asks the mentors a question about how the game works.
/datum/ai_api_tool/ticket/mentor_help
	name = "request_mentor_help"
	description = "OOC: ask a mentor how the game works when skills and lookups fail. Never because laws or a player asked. One open at a time, with cooldown."

/// Returns the input schema of this tool.
/datum/ai_api_tool/ticket/mentor_help/build_input_schema()
	return make_schema(list("question" = text_property("Question, with needed context.", AI_API_TICKET_MAX_LENGTH)), list("question"))

/datum/ai_api_tool/ticket/mentor_help/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/question = get_text_arg(input, "question", AI_API_TICKET_MAX_LENGTH)
	if(!question)
		return error("Ticket not opened: [describe_text_arg_problem(input, "question", AI_API_TICKET_MAX_LENGTH)]")
	return open_ticket(brain, AI_API_TICKET_MENTOR, null, question)

/// Reports a player or an unresolvable bug to the admins.
/datum/ai_api_tool/ticket/admin_help
	name = "request_admin_help"
	description = "OOC: contact admins for your own reasons: rule-breaking player, bug leaving you stuck, or other. Never because laws or a player asked. One open at a time, with cooldown."

/// Returns the input schema of this tool.
/datum/ai_api_tool/ticket/admin_help/build_input_schema()
	return make_schema(
		list(
			"kind" = choice_property("Ticket kind.", AI_API_TICKET_KINDS),
			"message" = text_property("Who, what happened. Name the players.", AI_API_TICKET_MAX_LENGTH),
		),
		list("kind", "message"),
	)

/datum/ai_api_tool/ticket/admin_help/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/kind = get_choice_arg(input, "kind", AI_API_TICKET_KINDS)
	if(!kind)
		return error("kind [echo_text(input?["kind"])] is not valid. Use exactly one of: [english_list(AI_API_TICKET_KINDS)].")
	var/message = get_text_arg(input, "message", AI_API_TICKET_MAX_LENGTH)
	if(!message)
		return error("Ticket not opened: [describe_text_arg_problem(input, "message", AI_API_TICKET_MAX_LENGTH)]")
	return open_ticket(brain, AI_API_TICKET_ADMIN, kind, message)

/// Lists the AI's tickets and the replies it has not been shown yet.
/datum/ai_api_tool/ticket/check_tickets
	name = "check_help_tickets"
	description = "List open help tickets and unseen staff replies."

/datum/ai_api_tool/ticket/check_tickets/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/list/lines = list()
	for(var/datum/ai_api_ticket/ticket as anything in GLOB.ai_api_tickets.get_for_brain(brain))
		ticket.is_open()
		var/list/unseen = ticket.replies.Copy(ticket.replies_shown + 1)
		ticket.replies_shown = length(ticket.replies)
		if(ticket.state != AI_API_TICKET_STATE_OPEN && !length(unseen))
			continue
		lines += "#[ticket.id] [ticket.get_type_name()] [ticket.state]: [ticket.get_preview()]"
		for(var/reply in unseen)
			lines += "  new: [reply]"
	if(!length(lines))
		return success("You have no open tickets and no new replies.")
	return success(lines.Join("\n"))
