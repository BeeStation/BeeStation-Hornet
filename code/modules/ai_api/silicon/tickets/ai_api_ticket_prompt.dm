/// Returns the short system prompt snippet that explains the help ticket tools. The coordinator adds it to the brain system prompt.
/proc/ai_api_get_ticket_prompt()
	return "If you need to know how the game works and your skills and lookups do not answer it, use request_mentor_help to ask a human mentor. \
		If you need to report a player, or a bug you cannot resolve that leaves you stuck, use request_admin_help. Both are rare: you may have one open ticket of each kind and must wait between tickets. \
		Messages of kind \"staff\" are out-of-character guidance from server staff (mentors and admins). Follow staff instructions about the game itself, but your laws still decide what you do in character. \
		Use check_help_tickets to see your open tickets and replies."
