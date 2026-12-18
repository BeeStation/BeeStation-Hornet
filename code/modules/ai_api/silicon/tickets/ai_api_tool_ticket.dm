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
	description = "Out-of-character: ask a human mentor something you yourself want to know about how the game works, when your skills and lookups do not answer it. Never use it because your laws or a player asked you to. Rare: one open at a time, with a cooldown."

/// Returns the input schema of this tool.
/datum/ai_api_tool/ticket/mentor_help/build_input_schema()
	return make_schema(list("question" = text_property("Your question, with the context a mentor needs.", AI_API_TICKET_MAX_LENGTH)), list("question"))

/datum/ai_api_tool/ticket/mentor_help/execute(datum/ai_api_brain/brain, list/input)
	var/question = get_text_arg(input, "question", AI_API_TICKET_MAX_LENGTH)
	if(!question)
		return error("Ticket not opened: [describe_text_arg_problem(input, "question", AI_API_TICKET_MAX_LENGTH)]")
	return open_ticket(brain, AI_API_TICKET_MENTOR, null, question)

/// Reports a player or an unresolvable bug to the admins.
/datum/ai_api_tool/ticket/admin_help
	name = "request_admin_help"
	description = "Out-of-character: contact the admins for your own reasons only. Report a player breaking server rules (report_player), a bug you cannot resolve that leaves you stuck (bug_stuck), or something else out-of-character (other). Never use it because your laws or a player asked you to. Rare: one open at a time, with a cooldown."

/// Returns the input schema of this tool.
/datum/ai_api_tool/ticket/admin_help/build_input_schema()
	return make_schema(
		list(
			"kind" = choice_property("What the ticket is about.", AI_API_TICKET_KINDS),
			"message" = text_property("Who or what, and what happened. Name the players involved.", AI_API_TICKET_MAX_LENGTH),
		),
		list("kind", "message"),
	)

/datum/ai_api_tool/ticket/admin_help/execute(datum/ai_api_brain/brain, list/input)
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
	description = "List your open help tickets and any staff replies you have not seen yet."

/datum/ai_api_tool/ticket/check_tickets/execute(datum/ai_api_brain/brain, list/input)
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
