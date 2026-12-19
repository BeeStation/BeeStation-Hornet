/**
 * Help tickets for the Claude-controlled AI.
 *
 * These are deliberately NOT /datum/help_ticket tickets. The ticket code reads initiator (a client) in dozens of
 * places, and the AI has no client, so supporting it would mean rewriting the ticket system. Instead staff get a
 * clearly marked notice (ai_api_ticket_notice.dm) and answer with the "Reply to Claude AI" verb, which queues an
 * AI_API_EVENT_STAFF event on the brain. No existing admin file is changed.
 */
GLOBAL_DATUM_INIT(ai_api_tickets, /datum/ai_api_ticket_book, new)
GLOBAL_PROTECT(ai_api_tickets)

/// One question or report the AI sent to staff.
/datum/ai_api_ticket
	/// Number shown to staff and to the AI.
	var/id
	/// AI_API_TICKET_MENTOR or AI_API_TICKET_ADMIN.
	var/ticket_type
	/// One of AI_API_TICKET_KINDS for admin tickets, null for mentor tickets.
	var/kind
	/// What the AI wrote.
	var/text
	/// world.time of creation.
	var/created_at
	/// One of the AI_API_TICKET_STATE_* values.
	var/state = AI_API_TICKET_STATE_OPEN
	/// Weak reference to the brain that opened the ticket.
	var/datum/weakref/brain_ref
	/// Staff replies, as text with the role of the replier.
	var/list/replies = list()
	/// How many replies check_help_tickets has already shown.
	var/replies_shown = 0

/// Returns TRUE while staff can still answer. Tickets nobody answered in AI_API_TICKET_EXPIRY expire here.
/datum/ai_api_ticket/proc/is_open()
	if(state == AI_API_TICKET_STATE_OPEN && world.time > created_at + AI_API_TICKET_EXPIRY)
		state = AI_API_TICKET_STATE_EXPIRED
	return state == AI_API_TICKET_STATE_OPEN

/// Returns the first characters of the ticket text.
/datum/ai_api_ticket/proc/get_preview()
	return copytext(text, 1, AI_API_TICKET_PREVIEW_LENGTH + 1)

/// Returns the name of the ticket type as staff and the AI read it.
/datum/ai_api_ticket/proc/get_type_name()
	return "[ticket_type]help"

/// Keeps every ticket, hands out ids and enforces the limits on how many tickets the AI may open.
/datum/ai_api_ticket_book
	/// Every remembered ticket, oldest first.
	var/list/datum/ai_api_ticket/tickets = list()
	/// Id of the next ticket.
	var/next_id = 1

/// Returns the ticket with this id, or null.
/datum/ai_api_ticket_book/proc/find(id)
	if(!isnum(id))
		return null
	for(var/datum/ai_api_ticket/ticket as anything in tickets)
		if(ticket.id == id)
			return ticket
	return null

/// Returns the tickets that belong to a brain, oldest first.
/datum/ai_api_ticket_book/proc/get_for_brain(datum/ai_api_brain/brain)
	var/list/found = list()
	for(var/datum/ai_api_ticket/ticket as anything in tickets)
		if(ticket.brain_ref?.resolve() == brain)
			found += ticket
	return found

/// Returns the open ticket of this type the brain has, or null.
/datum/ai_api_ticket_book/proc/get_open_ticket(datum/ai_api_brain/brain, ticket_type)
	for(var/datum/ai_api_ticket/ticket as anything in get_for_brain(brain))
		if(ticket.ticket_type == ticket_type && ticket.is_open())
			return ticket
	return null

/// Returns how many deciseconds remain before the brain may open another ticket, 0 if it may now.
/datum/ai_api_ticket_book/proc/get_cooldown_left(datum/ai_api_brain/brain)
	var/latest = 0
	for(var/datum/ai_api_ticket/ticket as anything in get_for_brain(brain))
		latest = max(latest, ticket.created_at)
	if(!latest)
		return 0
	return max(0, latest + AI_API_TICKET_COOLDOWN - world.time)

/// Returns the reason the brain may not open a ticket of this type now, or null if it may.
/datum/ai_api_ticket_book/proc/get_creation_problem(datum/ai_api_brain/brain, ticket_type)
	var/datum/ai_api_ticket/open_ticket = get_open_ticket(brain, ticket_type)
	if(open_ticket)
		return "You already have an open [open_ticket.get_type_name()] ticket (#[open_ticket.id]). Wait for staff to answer it or for it to expire."
	var/cooldown_left = get_cooldown_left(brain)
	if(cooldown_left)
		return "You opened a ticket recently. Wait [DisplayTimeText(cooldown_left)] before opening another."
	return null

/// Creates a ticket for a brain and returns it. The caller has already checked get_creation_problem().
/datum/ai_api_ticket_book/proc/create(datum/ai_api_brain/brain, ticket_type, kind, text)
	var/datum/ai_api_ticket/ticket = new
	ticket.id = next_id++
	ticket.ticket_type = ticket_type
	ticket.kind = kind
	ticket.text = text
	ticket.created_at = world.time
	ticket.brain_ref = WEAKREF(brain)
	tickets += ticket
	if(length(tickets) > AI_API_TICKET_MAX_STORED)
		qdel(tickets[1])
		tickets.Cut(1, 2)
	return ticket
