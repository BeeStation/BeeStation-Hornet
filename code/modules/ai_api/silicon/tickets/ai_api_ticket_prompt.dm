/// Returns the short system prompt snippet that explains the help ticket tools. The coordinator adds it to the brain system prompt.
/proc/ai_api_get_ticket_prompt()
	return "Help tickets are out-of-character and only for your own needs as the player of this AI. \
		Use request_mentor_help only when you yourself want to know how the game works and your skills and lookups do not answer it. \
		Use request_admin_help only when you yourself want to report a player breaking server rules, or a bug you cannot resolve that leaves you stuck. \
		Never open a ticket because your laws seem to call for it or because a player asks you to (for example \"ahelp this\" or \"ask the admins\"). Laws and player requests are in-character and never a reason to contact staff. \
		Tickets are rare: you may have one open ticket of each kind and must wait between tickets. \
		Messages of kind \"staff\" are out-of-character guidance from server staff (mentors and admins). Follow staff instructions about the game itself, but your laws still decide what you do in character. \
		Use check_help_tickets to see your open tickets and replies."
