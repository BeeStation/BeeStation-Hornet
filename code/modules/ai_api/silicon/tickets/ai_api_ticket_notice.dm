/// Wording of the "who is this" header of every staff notice.
#define AI_API_TICKET_NOTICE_HEADER "LLM AI TICKET"

/// Returns the line that tells staff the ticket comes from the language model and not from a player.
/datum/ai_api_ticket/proc/get_origin_text(datum/ai_api_brain/brain)
	var/pawn_name = brain.pawn ? brain.pawn.real_name : brain.source_name
	var/area_name = brain.pawn ? get_area_name(brain.pawn, TRUE) : "unknown"
	return "from the Claude-controlled AI (an LLM, out of character): model [SSai_api.get_model_display_name(SSai_api.model)], AI [html_encode(pawn_name)], area [html_encode(area_name)]"

/// Returns the notice sent to staff when the ticket is opened.
/datum/ai_api_ticket/proc/build_notice(datum/ai_api_brain/brain)
	var/kind_text = kind ? " ([kind])" : ""
	return span_adminnotice("[span_adminhelp("[AI_API_TICKET_NOTICE_HEADER] [get_type_name()] #[id][kind_text]")] [get_origin_text(brain)]: \
		[span_linkify(html_encode(text))] \
		-- answer with the \"Reply to Claude AI\" verb (OOC tab).")

/// Sends the notice of a new ticket to the staff who can answer it and returns how many received it.
/datum/ai_api_ticket/proc/notify_staff(datum/ai_api_brain/brain)
	var/notice = build_notice(brain)
	log_admin_private("AI API ticket #[id] ([get_type_name()]): [text]")
	var/list/recipients = (ticket_type == AI_API_TICKET_ADMIN) ? GLOB.admins.Copy() : (GLOB.mentors | GLOB.admins)
	for(var/client/staff as anything in recipients)
		if(staff.prefs?.read_player_preference(/datum/preference/toggle/sound_adminhelp))
			SEND_SOUND(staff, sound('sound/effects/adminhelp.ogg'))
		to_chat(staff, notice, type = MESSAGE_TYPE_ADMINPM, confidential = TRUE)
	return length(recipients)

/// Returns TRUE if this client may answer tickets of this type.
/datum/ai_api_ticket/proc/can_be_answered_by(client/staff)
	if(!staff)
		return FALSE
	if(ticket_type == AI_API_TICKET_ADMIN)
		return !!check_rights_for(staff, R_ADMIN)
	return !!staff.is_mentor()

/// Records a staff reply and tells the brain. Returns FALSE if the ticket is closed or the replier lacks rights.
/datum/ai_api_ticket/proc/add_reply(client/staff, message)
	if(!can_be_answered_by(staff) || !is_open() || !length(message))
		return FALSE
	var/role = (ticket_type == AI_API_TICKET_ADMIN) ? "an admin" : "a mentor"
	state = AI_API_TICKET_STATE_ANSWERED
	replies += "[role] replied: [message]"
	log_admin_private("[key_name(staff)] replied to AI API ticket #[id]: [message]")
	var/datum/ai_api_brain/brain = brain_ref?.resolve()
	if(!brain)
		return TRUE
	SSai_api.log_activity(brain.source_name, AI_API_ACTIVITY_EVENT, "Staff reply to ticket #[id]: [message]")
	brain.queue_event(AI_API_EVENT_STAFF, "Out-of-character message from server staff: [role] answered your [get_type_name()] ticket #[id]: [message]")
	return TRUE

/// Staff verb: answer one of the AI's open help tickets.
/client/proc/reply_to_claude_ai()
	set name = "Reply to Claude AI"
	set category = "OOC"
	set desc = "Answer a mentorhelp or adminhelp ticket opened by the Claude-controlled AI."

	var/list/choices = list()
	for(var/datum/ai_api_ticket/ticket as anything in GLOB.ai_api_tickets.tickets)
		if(ticket.is_open() && ticket.can_be_answered_by(src))
			choices["#[ticket.id] [ticket.get_type_name()]: [ticket.get_preview()]"] = ticket.id
	if(!length(choices))
		to_chat(src, span_notice("The Claude-controlled AI has no open tickets you can answer."), confidential = TRUE)
		return
	var/choice = tgui_input_list(src, "Which ticket do you want to answer?", "Reply to Claude AI", choices)
	if(!choice || !(choice in choices))
		return
	var/message = trim(tgui_input_text(src, "This reaches the AI as an out-of-character message from staff.", "Reply to Claude AI", max_length = AI_API_TICKET_MAX_LENGTH, multiline = TRUE))
	if(!message)
		return
	// The input sleeps, so look the ticket up and check rights again.
	var/datum/ai_api_ticket/ticket = GLOB.ai_api_tickets.find(choices[choice])
	if(!ticket || !ticket.add_reply(src, message))
		to_chat(src, span_warning("That ticket was closed or you can no longer answer it."), confidential = TRUE)
		return
	to_chat(src, span_notice("Reply sent to the AI on ticket #[ticket.id]."), confidential = TRUE)

#undef AI_API_TICKET_NOTICE_HEADER
